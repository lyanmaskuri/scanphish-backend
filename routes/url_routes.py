from flask import Blueprint, request, jsonify
import joblib
import pandas as pd

from feature_extraction.url_features import extract_url_features, is_trusted_domain


url_bp = Blueprint("url_bp", __name__)


# Load trained URL model
url_model = joblib.load("model/url_model.pkl")


# Check model classes
print("\n========== MODEL DEBUG ==========")
print("Model classes:", url_model.classes_)
print("=================================\n")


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


        # Known safe domains should not be misclassified by lexical features alone.
        if is_trusted_domain(url):
            return jsonify({
                "url": url,
                "prediction": 0,
                "confidence": 1.0,
                "probabilities": {"0": 1.0, "1": 0.0}
            })

        # Extract features
        features = extract_url_features(url)

        print("URL:", url)
        print("Features:", features)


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

        print("\nFeatures DataFrame:")
        print(features_df)


        # Make prediction
        prediction = url_model.predict(features_df)[0]


        # Get prediction probability
        probability = url_model.predict_proba(features_df)[0]


        # Debug output
        print("\n========== PREDICTION DEBUG ==========")
        print("Prediction:", prediction)
        print("Probability:", probability)
        print("Model classes:", url_model.classes_)
        print("======================================\n")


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
        return jsonify({
            "error": str(e)
        }), 500