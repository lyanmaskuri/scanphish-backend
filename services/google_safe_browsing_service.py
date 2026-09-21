import json
import os
from urllib.error import HTTPError, URLError
from urllib.request import Request, urlopen


SAFE_BROWSING_URL = "https://safebrowsing.googleapis.com/v4/threatMatches:find"
REQUEST_TIMEOUT_SECONDS = 8


def lookup_url(url):
    """Return Google Safe Browsing URL reputation without failing the scan."""
    api_key = os.environ.get("GOOGLE_SAFE_BROWSING_API_KEY")
    if not api_key:
        return {
            "status": "not_configured",
            "is_threat": False,
        }

    payload = {
        "client": {
            "clientId": "scanphish",
            "clientVersion": "1.0",
        },
        "threatInfo": {
            "threatTypes": [
                "MALWARE",
                "SOCIAL_ENGINEERING",
                "UNWANTED_SOFTWARE",
                "POTENTIALLY_HARMFUL_APPLICATION",
            ],
            "platformTypes": ["ANY_PLATFORM"],
            "threatEntryTypes": ["URL"],
            "threatEntries": [{"url": url}],
        },
    }
    request = Request(
        f"{SAFE_BROWSING_URL}?key={api_key}",
        data=json.dumps(payload).encode("utf-8"),
        headers={"Content-Type": "application/json"},
        method="POST",
    )

    try:
        with urlopen(request, timeout=REQUEST_TIMEOUT_SECONDS) as response:
            result = json.load(response)
    except HTTPError as error:
        if error.code in (400, 401, 403):
            return {
                "status": "configuration_error",
                "is_threat": False,
            }
        return {
            "status": "unavailable",
            "is_threat": False,
        }
    except (URLError, TimeoutError, json.JSONDecodeError):
        return {
            "status": "unavailable",
            "is_threat": False,
        }

    matches = result.get("matches", [])
    return {
        "status": "available",
        "is_threat": bool(matches),
        "threat_types": sorted({match.get("threatType", "unknown") for match in matches}),
    }