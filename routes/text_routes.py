import logging
from flask import Blueprint, request, jsonify
import joblib

from preprocessing.text_preprocessing import preprocess_text

logger = logging.getLogger(__name__)

text_bp = Blueprint("text_bp", __name__)


# Load trained SMS/text phishing model + TF-IDF vectorizer
phishing_model = joblib.load("model/phishing_model.pkl")
tfidf_vectorizer = joblib.load("model/tfidf_vectorizer.pkl")

# Tuned threshold: derived from precision-recall optimisation on the validation
# set to balance false positives and false negatives.
# NOTE: for this model, 0 = ham (legitimate), 1 = spam/smishing (phishing)
SMS_PHISHING_THRESHOLD = 0.5595505833625793


@text_bp.route("/predict-text", methods=["POST"])
def predict_text():

    try:
        data = request.get_json()
        if not data:
            return jsonify({"error": "Request body must be JSON"}), 400

        text = data.get("text")

        if not text:
            return jsonify({
                "error": "Text is required"
            }), 400

        if len(text) > 10000:
            return jsonify({
                "error": "Text exceeds maximum allowed length of 10,000 characters"
            }), 400

        cleaned_text = preprocess_text(text)
        features = tfidf_vectorizer.transform([cleaned_text])

        probability = phishing_model.predict_proba(features)[0]
        phishing_probability = float(
            probability[list(phishing_model.classes_).index(1)]
        )
        prediction = int(phishing_probability >= SMS_PHISHING_THRESHOLD)

        return jsonify({
            "text": text,
            "prediction": int(prediction),
            "confidence": float(max(probability)),
            "probabilities": {
                str(phishing_model.classes_[0]): float(probability[0]),
                str(phishing_model.classes_[1]): float(probability[1])
            }
        })

    except Exception as e:
        logger.exception("Error during text prediction")
        return jsonify({
            "error": "An internal error occurred during prediction. Please try again."
        }), 500
