import re
import logging

from flask import Blueprint, request, jsonify
import joblib
import pandas as pd

from feature_extraction.url_features import extract_url_features, is_trusted_domain
from preprocessing.text_preprocessing import preprocess_text
from services.blacklist_service import lookup as blacklist_lookup

logger = logging.getLogger(__name__)

combined_bp = Blueprint("combined_bp", __name__)


# =========================
# Load trained ML models
# =========================

url_model = joblib.load("model/url_model.pkl")
phishing_model = joblib.load("model/phishing_model.pkl")
tfidf_vectorizer = joblib.load("model/tfidf_vectorizer.pkl")


# =========================
# URL feature names
# =========================

URL_FEATURE_NAMES = [
    "URLLength",
    "DomainLength",
    "IsDomainIP",
    "TLDLength",
    "NoOfSubDomain",
    "HasObfuscation",
    "NoOfObfuscatedChar",
    "ObfuscationRatio",
    "NoOfLettersInURL",
    "LetterRatioInURL",
    "NoOfDegitsInURL",
    "DegitRatioInURL",
    "NoOfEqualsInURL",
    "NoOfQMarkInURL",
    "NoOfAmpersandInURL",
    "NoOfOtherSpecialCharsInURL",
    "SpacialCharRatioInURL",
    "IsHTTPS",
]

PHISHING_THRESHOLD = 0.80
# Raised from 0.35 — the original value was too sensitive and flagged many
# normal long URLs (e.g. with tracking query strings) as suspicious.
SUSPICIOUS_THRESHOLD = 0.50
SMS_PHISHING_THRESHOLD = 0.75


# =========================
# URL extraction
# =========================
#
# Allows OCR line breaks inside a URL.
#
# Example OCR:
#
# https://secure-account-
# verification.com
#
# Will become:
#
# https://secure-account-verification.com
#

URL_REGEX = re.compile(
    r"(?:https?://[^\s]+|(?:(?:[a-zA-Z0-9-]+\.)+[a-zA-Z]{2,})(?:/[^\s]*)?)",
    re.IGNORECASE,
)

MALFORMED_URL_SCHEME = re.compile(
    r"(https?)\s*:\s*[|Il!1]\s*/\s*/?",
    re.IGNORECASE,
)

SPACED_URL_SCHEME = re.compile(
    r"(https?)\s*:\s*/\s*/?\s*",
    re.IGNORECASE,
)

URL_FRAGMENT_BREAK = re.compile(
    r"(https?://[^\s]*-)\s+"
    r"(?=[A-Za-z0-9][A-Za-z0-9.-]*\.[A-Za-z]{2,}(?:\b|/))",
    re.IGNORECASE,
)


def extract_urls(text):
    """
    Extract URLs from OCR text.

    Handles URLs that are split across lines by OCR.
    """

    # OCR commonly wraps a long URL onto the next line. Join only when the
    # following line looks like the continuation of a domain, not normal text.
    normalized_text = MALFORMED_URL_SCHEME.sub(r"\1://", text)
    normalized_text = SPACED_URL_SCHEME.sub(r"\1://", normalized_text)
    previous_text = None
    while normalized_text != previous_text:
        previous_text = normalized_text
        normalized_text = URL_FRAGMENT_BREAK.sub(r"\1", normalized_text)

    matches = URL_REGEX.findall(normalized_text)

    cleaned_urls = []

    for url in matches:
        # Remove whitespace/newlines inserted by OCR
        url = re.sub(r"\s+", "", url)

        # Fix common OCR character substitutions inside URLs
        # Comma misread as dot in domain/path (e.g. google,com -> google.com)
        url = re.sub(r"(?<=[A-Za-z0-9]),(?=[A-Za-z0-9])", ".", url)
        # Backslash misread as forward slash
        url = url.replace("\\", "/")
        # Middle dot / interpunct misread as dot
        url = url.replace("\u00b7", ".").replace("\u2022", ".")
        # Pipe misread as slash in URL path (e.g. google.com|path -> google.com/path)
        # Replace all pipes after the scheme (python re has no variable lookbehind)
        url = re.sub(r"\|", "/", url)
        # Exclamation misread as slash inside path segments
        url = re.sub(r"(?<=/)[!](?=[^\s])", "/", url)

        # Remove common punctuation accidentally captured at the end
        url = url.rstrip(".,!?;:)]}\"'")

        if url and url not in cleaned_urls:
            cleaned_urls.append(url)

    return cleaned_urls


# =========================
# Analyze URL
# =========================

def analyze_url(url):

    shortened_url = re.match(
        r"https?://(?:www\.)?(bit\.ly|tinyurl\.com|t\.co|goo\.gl|ow\.ly|is\.gd|buff\.ly)(?:/|$)",
        url,
        re.IGNORECASE,
    ) is not None

    if is_trusted_domain(url):
        return {
            "url": url,
            "is_phishing": False,
            "is_suspicious": False,
            "verdict": "legitimate",
            "local_is_phishing": False,
            "risk_score": 0.0,
            "confidence": 1.0,
            "reference_checks": {
                "https": url.lower().startswith("https://"),
                "shortened_url": shortened_url,
                "domain_age": "not_configured",
            },
        }

    # Check blacklist table (known phishing URLs from trusted feeds)
    try:
        blacklist_hit = blacklist_lookup(url)
    except Exception:
        blacklist_hit = None

    if blacklist_hit:
        return {
            "url": url,
            "is_phishing": True,
            "is_suspicious": True,
            "verdict": "phishing",
            "local_is_phishing": True,
            "risk_score": 1.0,
            "confidence": 1.0,
            "blacklist": {
                "matched": True,
                "source": blacklist_hit["source"],
            },
            "reference_checks": {
                "https": url.lower().startswith("https://"),
                "shortened_url": shortened_url,
                "domain_age": "not_configured",
            },
        }

    # Extract lexical URL features
    features = extract_url_features(url)

    # Convert features into DataFrame
    features_df = pd.DataFrame(
        [features],
        columns=URL_FEATURE_NAMES
    )

    # Predict using trained URL model
    prediction = url_model.predict(features_df)[0]

    probability = url_model.predict_proba(features_df)[0]

    # URL model encoding: 0 = legitimate, 1 = phishing.

    phishing_probability = float(
        probability[list(url_model.classes_).index(1)]
    )
    local_verdict = (
        "phishing"
        if phishing_probability >= PHISHING_THRESHOLD
        else "suspicious"
        if phishing_probability >= SUSPICIOUS_THRESHOLD
        else "legitimate"
    )
    local_is_phishing = local_verdict == "phishing"

    verdict = local_verdict

    uncertainty_warning = (
        "This result is uncertain. Verify through the official website or "
        "contact the organization directly."
        if verdict == "suspicious" or SUSPICIOUS_THRESHOLD <= phishing_probability < PHISHING_THRESHOLD
        else None
    )

    return {
        "url": url,
        "is_phishing": verdict == "phishing",
        "is_suspicious": verdict != "legitimate",
        "verdict": verdict,
        "local_is_phishing": bool(local_is_phishing),
        "risk_score": phishing_probability,
        "confidence": float(max(probability)),
        "uncertainty_warning": uncertainty_warning,
        "reference_checks": {
            "https": url.lower().startswith("https://"),
            "shortened_url": shortened_url,
            "domain_age": "not_configured",
        },
    }


# =========================
# Analyze text
# =========================

def analyze_text(text):

    # Preprocess OCR text
    cleaned = preprocess_text(text)

    # Convert text into TF-IDF features
    vec = tfidf_vectorizer.transform([cleaned])

    # Predict using trained phishing text model
    probability = phishing_model.predict_proba(vec)[0]

    # IMPORTANT:
    # phishing_model encoding:
    # 1 = phishing
    # 0 = legitimate

    phishing_probability = float(
        probability[list(phishing_model.classes_).index(1)]
    )
    verdict = (
        "phishing"
        if phishing_probability >= SMS_PHISHING_THRESHOLD
        else "suspicious"
        if phishing_probability >= SUSPICIOUS_THRESHOLD
        else "legitimate"
    )
    uncertainty_warning = (
        "This result is uncertain. Verify through the official website or "
        "contact the organization directly."
        if verdict == "suspicious" or SUSPICIOUS_THRESHOLD <= phishing_probability < PHISHING_THRESHOLD
        else None
    )

    return {
        "is_phishing": verdict == "phishing",
        "is_suspicious": verdict != "legitimate",
        "verdict": verdict,
        "risk_score": phishing_probability,
        "confidence": float(max(probability)),
        "uncertainty_warning": uncertainty_warning,
    }


# =========================
# Scan endpoint
# =========================

@combined_bp.route("/scan", methods=["POST"])
def scan():

    try:

        # Get JSON request
        data = request.get_json()

        if not data:
            return jsonify({
                "error": "Request body is required"
            }), 400

        raw_text = data.get("text")

        if not raw_text:
            return jsonify({
                "error": "Text is required"
            }), 400

        # Validate input length to prevent memory exhaustion / DoS
        if len(raw_text) > 10000:
            return jsonify({
                "error": "Text exceeds maximum allowed length of 10,000 characters"
            }), 400


        # =========================
        # 1. Extract URLs
        # =========================

        found_urls = extract_urls(raw_text)

        # Analyze each URL
        url_results = [
            analyze_url(url)
            for url in found_urls
        ]


        # =========================
        # 2. Analyze full message
        # =========================

        # If the message is only links (no other words), skip text analysis.
        has_message_text = bool(
            re.search(r"[A-Za-z0-9]", URL_REGEX.sub("", raw_text))
        )

        if has_message_text or not found_urls:
            text_result = analyze_text(raw_text)
        else:
            text_result = {
                "is_phishing": False,
                "is_suspicious": False,
            }


        # Check if all detected URLs belong to verified trusted domains
        all_urls_trusted = (
            bool(found_urls)
            and all(
                is_trusted_domain(result["url"]) and not result["is_phishing"]
                for result in url_results
            )
        )

        # If every link in the message points to an officially trusted domain
        # (e.g. Google, Apple, Microsoft, Roblox), security phrasing
        # ("detected new sign-in", "security activity") is characteristic of
        # genuine automated service alerts rather than phishing lures.
        if all_urls_trusted and text_result:
            text_result["is_phishing"] = False
            text_result["is_suspicious"] = False
            text_result["verdict"] = "legitimate"

        any_url_phishing = any(
            result["is_phishing"]
            for result in url_results
        )
        any_url_suspicious = any(
            result["is_suspicious"]
            for result in url_results
        )
        any_suspicious = any_url_suspicious or text_result["is_suspicious"]

        # Text-only phishing (no suspicious URLs) produces "suspicious", not
        # "phishing". The hardest verdict requires a URL signal or both the
        # text model and at least one other suspicious signal agreeing.
        overall_verdict = (
            "phishing"
            if any_url_phishing or (text_result["is_phishing"] and any_url_suspicious)
            else "suspicious"
            if text_result["is_phishing"] or any_suspicious
            else "legitimate"
        )
        uncertainty_warning = (
            "This result is uncertain. Verify through the official website or "
            "contact the organization directly."
            if overall_verdict == "suspicious"
            else None
        )


        # =========================
        # 4. Return result
        # =========================

        return jsonify({

            "original_text": raw_text,

            "urls_found": url_results,

            "text_analysis": text_result if (has_message_text or not found_urls) else None,

            "overall_verdict": overall_verdict,

            "uncertainty_warning": uncertainty_warning,
        })


    except Exception as e:
        logger.exception("Error during scan processing")
        return jsonify({
            "error": "An internal error occurred during scan. Please try again."
        }), 500