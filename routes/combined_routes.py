import re
from flask import Blueprint, request, jsonify
import joblib
import pandas as pd

from feature_extraction.url_features import extract_url_features
from preprocessing.text_preprocessing import preprocess_text


combined_bp = Blueprint("combined_bp", __name__)

url_model = joblib.load("model/url_model.pkl")
phishing_model = joblib.load("model/phishing_model.pkl")
tfidf_vectorizer = joblib.load("model/tfidf_vectorizer.pkl")

URL_FEATURE_NAMES = [
    "URLLength", "DomainLength", "IsDomainIP", "TLDLength", "NoOfSubDomain",
    "HasObfuscation", "NoOfObfuscatedChar", "ObfuscationRatio",
    "NoOfLettersInURL", "LetterRatioInURL", "NoOfDegitsInURL", "DegitRatioInURL",
    "NoOfEqualsInURL", "NoOfQMarkInURL", "NoOfAmpersandInURL",
    "NoOfOtherSpecialCharsInURL", "SpacialCharRatioInURL", "IsHTTPS"
]

URL_REGEX = re.compile(r"(https?://\S+|www\.\S+|\b[a-zA-Z0-9.-]+\.(?:com|net|org|my|tk|info|xyz|online)\b\S*)")


def analyze_url(url):
    features = extract_url_features(url)
    features_df = pd.DataFrame([features], columns=URL_FEATURE_NAMES)
    prediction = url_model.predict(features_df)[0]
    probability = url_model.predict_proba(features_df)[0]
    # NOTE: url_model encoding -> 1 = legitimate, 0 = phishing
    is_phishing = (prediction == 0)
    confidence = float(max(probability))
    return {
        "url": url,
        "is_phishing": bool(is_phishing),
        "confidence": confidence
    }


def analyze_text(text):
    cleaned = preprocess_text(text)
    vec = tfidf_vectorizer.transform([cleaned])
    prediction = phishing_model.predict(vec)[0]
    probability = phishing_model.predict_proba(vec)[0]
    # NOTE: phishing_model encoding -> 1 = phishing, 0 = legitimate
    is_phishing = (prediction == 1)
    confidence = float(max(probability))
    return {
        "is_phishing": bool(is_phishing),
        "confidence": confidence
    }


@combined_bp.route("/scan", methods=["POST"])
def scan():
    try:
        data = request.get_json()
        raw_text = data.get("text")

        if not raw_text:
            return jsonify({"error": "Text is required"}), 400

        # 1. Extract URLs from the message
        found_urls = URL_REGEX.findall(raw_text)

        url_results = [analyze_url(u) for u in found_urls]

        # 2. Analyze the full message text (SMS/smishing content)
        text_result = analyze_text(raw_text)

        # 3. Combine verdict: phishing if ANY component flags phishing
        any_url_phishing = any(r["is_phishing"] for r in url_results)
        overall_is_phishing = any_url_phishing or text_result["is_phishing"]

        return jsonify({
            "original_text": raw_text,
            "urls_found": url_results,
            "text_analysis": text_result,
            "overall_verdict": "phishing" if overall_is_phishing else "legitimate"
        })

    except Exception as e:
        return jsonify({"error": str(e)}), 500