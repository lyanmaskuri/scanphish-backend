import os
import hmac
import logging
from flask import Flask, jsonify, request
from flask_cors import CORS

from routes.url_routes import url_bp
from routes.text_routes import text_bp
from routes.combined_routes import combined_bp

logging.basicConfig(level=logging.INFO)
logger = logging.getLogger("scanphish")

app = Flask(__name__)

# Enforce strict 1MB maximum payload size to mitigate DoS / OOM crashes
app.config["MAX_CONTENT_LENGTH"] = 1 * 1024 * 1024

# CORS configuration: Allow localhost dev ports and optional production dashboard URL
allowed_origins = [
    r"^https?://localhost(:\d+)?$",
    r"^https?://127\.0\.0\.1(:\d+)?$",
]
if os.environ.get("DASHBOARD_URL"):
    allowed_origins.append(os.environ.get("DASHBOARD_URL"))

CORS(app, origins=allowed_origins)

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
    # Use constant-time comparison to prevent timing attacks
    if not hmac.compare_digest(provided, _API_KEY):
        return jsonify({"error": "Unauthorized"}), 401


@app.errorhandler(413)
def request_entity_too_large(error):
    return jsonify({"error": "Payload too large. Maximum allowed size is 1MB."}), 413


@app.route("/")
def home():
    return jsonify({
        "message": "ScanPhish Backend is running!"
    })


if __name__ == "__main__":
    port = int(os.environ.get("PORT", 5000))
    app.run(host="0.0.0.0", port=port)
