from flask import Flask, jsonify, request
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


# =========================
# API key authentication
# =========================
# Set the SCANPHISH_API_KEY environment variable on Render to enable auth.
# The mobile app must send:  X-API-Key: <key>
# If the env var is not set, auth is skipped (useful for local development).

_API_KEY = os.environ.get("SCANPHISH_API_KEY")

UNPROTECTED_PATHS = {"/"}


@app.before_request
def check_api_key():
    if not _API_KEY:
        return  # Auth not configured — allow all (local dev)
    if request.path in UNPROTECTED_PATHS:
        return  # Health-check endpoint is always open
    provided = request.headers.get("X-API-Key", "")
    if provided != _API_KEY:
        return jsonify({"error": "Unauthorized"}), 401


@app.route("/")
def home():
    return jsonify({
        "message": "ScanPhish Backend is running!"
    })


if __name__ == "__main__":
    port = int(os.environ.get("PORT", 5000))
    app.run(host="0.0.0.0", port=port)
