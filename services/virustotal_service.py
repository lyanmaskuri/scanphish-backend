import base64
import json
import os
from urllib.error import HTTPError, URLError
from urllib.request import Request, urlopen


VIRUSTOTAL_URL = "https://www.virustotal.com/api/v3/urls"
REQUEST_TIMEOUT_SECONDS = 8


def lookup_url(url):
    """Return VirusTotal URL reputation without failing the local scan."""
    api_key = os.environ.get("VIRUSTOTAL_API_KEY")
    if not api_key:
        return {
            "status": "not_configured",
            "is_malicious": False,
        }

    url_id = base64.urlsafe_b64encode(url.encode("utf-8")).decode("ascii").rstrip("=")
    request = Request(
        f"{VIRUSTOTAL_URL}/{url_id}",
        headers={
            "accept": "application/json",
            "x-apikey": api_key,
        },
        method="GET",
    )

    try:
        with urlopen(request, timeout=REQUEST_TIMEOUT_SECONDS) as response:
            payload = json.load(response)
    except HTTPError as error:
        if error.code == 404:
            return {
                "status": "not_found",
                "is_malicious": False,
            }
        return {
            "status": "unavailable",
            "is_malicious": False,
        }
    except (URLError, TimeoutError, json.JSONDecodeError):
        return {
            "status": "unavailable",
            "is_malicious": False,
        }

    attributes = payload.get("data", {}).get("attributes", {})
    stats = attributes.get("last_analysis_stats", {})
    malicious = int(stats.get("malicious", 0))
    suspicious = int(stats.get("suspicious", 0))

    return {
        "status": "available",
        "is_malicious": malicious > 0,
        "verdict": (
            "malicious"
            if malicious > 0
            else "suspicious"
            if suspicious > 0
            else "clean"
        ),
        "malicious": malicious,
        "suspicious": suspicious,
        "harmless": int(stats.get("harmless", 0)),
        "undetected": int(stats.get("undetected", 0)),
        "reputation": attributes.get("reputation", 0),
    }