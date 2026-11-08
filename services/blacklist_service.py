"""Blacklist table backed by SQLite.

Stores URLs known to be phishing, imported from trusted feeds
(OpenPhish). Used by analyze_url() before the ML model runs.
"""

import os
import sqlite3
from contextlib import closing
from urllib.parse import urlsplit

BASE_DIR = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
DB_PATH = os.environ.get(
    "BLACKLIST_DB_PATH", os.path.join(BASE_DIR, "data", "blacklist.db")
)

SCHEMA = """
CREATE TABLE IF NOT EXISTS blacklist (
    id          INTEGER PRIMARY KEY AUTOINCREMENT,
    url         TEXT NOT NULL UNIQUE,   -- normalized full URL
    domain      TEXT NOT NULL,          -- host without 'www.'
    domain_only INTEGER NOT NULL DEFAULT 0,  -- 1 = whole domain is blacklisted
    source      TEXT,                   -- 'OpenPhish', ...
    added_at    TEXT DEFAULT CURRENT_TIMESTAMP
);
CREATE INDEX IF NOT EXISTS idx_blacklist_domain ON blacklist(domain);
"""


_schema_initialized = False


def _connect():
    global _schema_initialized
    os.makedirs(os.path.dirname(DB_PATH), exist_ok=True)
    conn = sqlite3.connect(DB_PATH)
    if not _schema_initialized:
        conn.executescript(SCHEMA)
        _schema_initialized = True
    return conn


def normalize_url(url):
    """Return (normalized_url, domain, domain_only) or None if invalid."""
    url = (url or "").strip()
    if not url:
        return None
    if "://" not in url:
        url = "http://" + url
    try:
        parts = urlsplit(url)
        host = (parts.hostname or "").lower()
    except ValueError:
        return None
    if not host:
        return None
    if host.startswith("www."):
        host = host[4:]
    path = parts.path.rstrip("/")
    query = f"?{parts.query}" if parts.query else ""
    domain_only = 1 if not path and not query else 0
    normalized = f"{host}{path}{query}"
    return normalized, host, domain_only


def add_entries(entries, source):
    """Bulk insert an iterable of URLs. Returns number of new rows."""
    rows = []
    for raw in entries:
        norm = normalize_url(raw)
        if norm:
            rows.append((*norm, source))
    with closing(_connect()) as conn:
        before = conn.total_changes
        conn.executemany(
            "INSERT OR IGNORE INTO blacklist (url, domain, domain_only, source) "
            "VALUES (?, ?, ?, ?)",
            rows,
        )
        conn.commit()
        return conn.total_changes - before


def lookup(url):
    """Return the matching blacklist row as a dict, or None."""
    norm = normalize_url(url)
    if not norm:
        return None
    normalized, domain, _ = norm
    with closing(_connect()) as conn:
        row = conn.execute(
            "SELECT url, domain, source, added_at FROM blacklist "
            "WHERE url = ? OR (domain = ? AND domain_only = 1) LIMIT 1",
            (normalized, domain),
        ).fetchone()
    if not row:
        return None
    return {"url": row[0], "domain": row[1], "source": row[2], "added_at": row[3]}


def is_blacklisted(url):
    return lookup(url) is not None
