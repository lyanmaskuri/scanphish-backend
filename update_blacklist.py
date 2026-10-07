"""Download phishing URL feeds and load them into the blacklist table.

Usage:  python update_blacklist.py

Source:
  - OpenPhish community feed (no key needed)
"""

import urllib.request
from services.blacklist_service import add_entries

OPENPHISH_URL = "https://openphish.com/feed.txt"
USER_AGENT = "ScanPhish/1.0"


def fetch(url):
    req = urllib.request.Request(url, headers={"User-Agent": USER_AGENT})
    with urllib.request.urlopen(req, timeout=60) as resp:
        return resp.read().decode("utf-8", errors="ignore")


def load_openphish():
    text = fetch(OPENPHISH_URL)
    urls = [line.strip() for line in text.splitlines() if line.strip()]
    return len(urls), add_entries(urls, "OpenPhish")


if __name__ == "__main__":
    try:
        total, added = load_openphish()
        print(f"OpenPhish: {total} fetched, {added} new")
    except Exception as exc:
        print(f"OpenPhish: failed ({exc})")
