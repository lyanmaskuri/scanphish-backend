"""Download phishing URL feeds and load them into the blacklist table.

Usage:  python update_blacklist.py

Sources:
  - OpenPhish community feed (no key needed)
  - PhishTank verified online feed (optional: set PHISHTANK_API_KEY)
"""

import json
import os
import urllib.request

from services.blacklist_service import add_entries

OPENPHISH_URL = "https://openphish.com/feed.txt"
PHISHTANK_URL = "https://data.phishtank.com/data/{key}/online-valid.json"
PHISHTANK_ANON_URL = "https://data.phishtank.com/data/online-valid.json"
USER_AGENT = "phishtank/ScanPhish"


def fetch(url):
    req = urllib.request.Request(url, headers={"User-Agent": USER_AGENT})
    with urllib.request.urlopen(req, timeout=60) as resp:
        return resp.read().decode("utf-8", errors="ignore")


def load_openphish():
    text = fetch(OPENPHISH_URL)
    urls = [line.strip() for line in text.splitlines() if line.strip()]
    return len(urls), add_entries(urls, "OpenPhish")


def load_phishtank():
    key = os.environ.get("PHISHTANK_API_KEY")
    url = PHISHTANK_URL.format(key=key) if key else PHISHTANK_ANON_URL
    data = json.loads(fetch(url))
    urls = [item["url"] for item in data if item.get("url")]
    return len(urls), add_entries(urls, "PhishTank")


if __name__ == "__main__":
    for name, loader in (("OpenPhish", load_openphish), ("PhishTank", load_phishtank)):
        try:
            total, added = loader()
            print(f"{name}: {total} fetched, {added} new")
        except Exception as exc:  # keep going if one feed is down
            print(f"{name}: failed ({exc})")
