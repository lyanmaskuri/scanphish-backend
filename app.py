from flask import Flask, jsonify
from flask_cors import CORS
import os
from routes.url_routes import url_bp
from routes.text_routes import text_bp
from routes.combined_routes import combined_bp

app = Flask(__name__)
CORS(app)

app.register_blueprint(url_bp)
app.register_blueprint(text_bp)
app.register_blueprint(combined_bp)


@app.route("/")
def home():
    return jsonify({
        "message": "ScanPhish Backend is running!"
    })


if __name__ == "__main__":
    port = int(os.environ.get("PORT", 5000))
    app.run(host="0.0.0.0", port=port)