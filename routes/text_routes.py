from flask import Blueprint, request, jsonify
import joblib

from preprocessing.text_preprocessing import preprocess_text


text_bp = Blueprint("text_bp", __name__)


# Load trained SMS/text phishing model + TF-IDF vectorizer
phishing_model = joblib.load("model/phishing_model.pkl")
tfidf_vectorizer = joblib.load("model/tfidf_vectorizer.pkl")
SMS_PHISHING_THRESHOLD = 0.5595505833625793


print("\n========== TEXT MODEL DEBUG ==========")
print("Model classes:", phishing_model.classes_)
# NOTE: for this model, 0 = ham (legitimate), 1 = spam/smishing (phishing)
print("=======================================\n")


@text_bp.route("/predict-text", methods=["POST"])
def predict_text():

    try:
        data = request.get_json()
        text = data.get("text")

        if not text:
            return jsonify({
                "error": "Text is required"
            }), 400

        cleaned_text = preprocess_text(text)

        print("Original text:", text)
        print("Cleaned text:", cleaned_text)

        features = tfidf_vectorizer.transform([cleaned_text])

        probability = phishing_model.predict_proba(features)[0]
        phishing_probability = float(
            probability[list(phishing_model.classes_).index(1)]
        )
        prediction = int(phishing_probability >= SMS_PHISHING_THRESHOLD)

        print("\n========== PREDICTION DEBUG ==========")
        print("Prediction:", prediction)
        print("Probability:", probability)
        print("Model classes:", phishing_model.classes_)
        print("=======================================\n")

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
        return jsonify({
            "error": str(e)
        }), 500