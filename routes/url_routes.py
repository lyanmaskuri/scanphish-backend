import logging
from flask import Blueprint, request, jsonify
import joblib
import pandas as pd

from feature_extraction.url_features import extract_url_features, is_trusted_domain
from services.blacklist_service import lookup as blacklist_lookup

logger = logging.getLogger(__name__)


url_bp = Blueprint("url_bp", __name__)


# Load trained URL model
url_model = joblib.load("model/url_model.pkl")


@url_bp.route("/predict-url", methods=["POST"])
def predict_url():

    try:
        # Get JSON data from request
        data = request.get_json()

        # Get URL
        url = data.get("url")

        # Check if URL is provided
        if not url:
            return jsonify({
                "error": "URL is required"
            }), 400

        # Validate URL length to prevent buffer/memory exhaustion attacks
        if len(url) > 2048:
            return jsonify({
                "error": "URL exceeds maximum allowed length of 2048 characters"
            }), 400

        # Known safe domains should not be misclassified by lexical features alone.
        if is_trusted_domain(url):
            return jsonify({
                "url": url,
                "prediction": 0,
                "confidence": 1.0,
                "probabilities": {"0": 1.0, "1": 0.0}
            })

        # Check blacklist table
        try:
            blacklist_hit = blacklist_lookup(url)
        except Exception:
            blacklist_hit = None

        if blacklist_hit:
            return jsonify({
                "url": url,
                "prediction": 1,
                "confidence": 1.0,
                "probabilities": {"0": 0.0, "1": 1.0},
                "blacklist": {
                    "matched": True,
                    "source": blacklist_hit["source"]
                }
            })

        # Extract features
        features = extract_url_features(url)

        # Feature names must match training
        feature_names = [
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
            "IsHTTPS"
        ]

        # Convert to DataFrame
        features_df = pd.DataFrame(
            [features],
            columns=feature_names
        )

        # Make prediction
        prediction = url_model.predict(features_df)[0]

        # Get prediction probability
        probability = url_model.predict_proba(features_df)[0]

        # Return raw model prediction only
        return jsonify({
            "url": url,
            "prediction": int(prediction),
            "confidence": float(max(probability)),
            "probabilities": {
                str(url_model.classes_[0]): float(probability[0]),
                str(url_model.classes_[1]): float(probability[1])
            }
        })

    except Exception as e:
        logger.exception("Error during URL prediction")
        return jsonify({
            "error": "An internal error occurred during prediction. Please try again."
        }), 500
