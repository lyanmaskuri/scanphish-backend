/**
 * ScanPhish Chrome Extension - Background Service Worker (Manifest V3)
 * Real-Time Phishing Threat Interception & Synchronisation with Supabase
 */

const SUPABASE_URL = "https://zilavlrjmyogqwwlwxqd.supabase.co";
const SUPABASE_ANON_KEY =
  "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6InppbGF2bHJqbXlvZ3F3d2x3eHFkIiwicm9sZSI6ImFub24iLCJpYXQiOjE3ODgzMzk1NzAsImV4cCI6MjEwMzkxNTU3MH0.bVPXXSItRW652Bo04-DXydpHGsL4FMb54w5c4o1M9M4";

// Local in-memory caches
let cachedUrls = new Set();
let cachedDomains = new Set();
let isProtectionEnabled = true;
let totalBlockedCount = 0;

// Initialize on install or startup
chrome.runtime.onInstalled.addListener(() => {
  console.log("[ScanPhish] Extension installed. Initializing threat database...");
  chrome.storage.local.get(["protectionEnabled", "totalBlocked"], (res) => {
    if (res.protectionEnabled === undefined) {
      chrome.storage.local.set({ protectionEnabled: true, totalBlocked: 0 });
    }
  });
  syncThreatList();
});

chrome.runtime.onStartup.addListener(() => {
  loadLocalState();
  syncThreatList();
});

// Load state from local storage
async function loadLocalState() {
  const data = await chrome.storage.local.get([
    "protectionEnabled",
    "totalBlocked",
    "blacklistedUrls",
    "blacklistedDomains",
  ]);
  isProtectionEnabled = data.protectionEnabled !== false;
  totalBlockedCount = data.totalBlocked || 0;
  if (data.blacklistedUrls) {
    cachedUrls = new Set(data.blacklistedUrls);
  }
  if (data.blacklistedDomains) {
    cachedDomains = new Set(data.blacklistedDomains);
  }
}

// Initial state load
loadLocalState();

// Normalize URL for consistent matching
function normalizeUrl(rawUrl) {
  try {
    const parsed = new URL(rawUrl);
    let path = parsed.pathname;
    if (path.endsWith("/") && path.length > 1) {
      path = path.slice(0, -1);
    }
    return (parsed.origin + path + parsed.search).toLowerCase();
  } catch {
    return rawUrl.trim().toLowerCase();
  }
}

// Extract hostname/domain
function extractDomain(rawUrl) {
  try {
    const parsed = new URL(rawUrl);
    return parsed.hostname.toLowerCase().replace(/^www\./, "");
  } catch {
    return "";
  }
}

// Sync latest phishing blocklist from Supabase
async function syncThreatList() {
  try {
    const response = await fetch(
      `${SUPABASE_URL}/rest/v1/public_links?select=url,domain,verdict&verdict=ilike.phishing&order=created_at.desc&limit=2000`,
      {
        headers: {
          apikey: SUPABASE_ANON_KEY,
          Authorization: `Bearer ${SUPABASE_ANON_KEY}`,
        },
      }
    );

    if (!response.ok) {
      throw new Error(`Supabase query failed with status ${response.status}`);
    }

    const data = await response.json();
    const urls = [];
    const domains = [];

    data.forEach((item) => {
      if (item.url) {
        urls.push(normalizeUrl(item.url));
      }
      if (item.domain) {
        domains.push(item.domain.toLowerCase().replace(/^www\./, ""));
      } else if (item.url) {
        const dom = extractDomain(item.url);
        if (dom) domains.push(dom);
      }
    });

    cachedUrls = new Set(urls);
    cachedDomains = new Set(domains);

    await chrome.storage.local.set({
      blacklistedUrls: Array.from(cachedUrls),
      blacklistedDomains: Array.from(cachedDomains),
      lastSyncTime: new Date().toISOString(),
      threatCount: urls.length,
    });

    console.log(
      `[ScanPhish] Synced ${urls.length} phishing threats and ${domains.length} domains.`
    );
    return { success: true, count: urls.length };
  } catch (err) {
    console.warn("[ScanPhish] Failed to sync with Supabase:", err);
    return { success: false, error: err.message };
  }
}

// Check whether a URL or Domain is phishing
async function checkIsPhishing(rawUrl) {
  if (!rawUrl) return false;

  const cleanUrl = normalizeUrl(rawUrl);
  const domain = extractDomain(rawUrl);

  // 1. Instant check against local cached lists
  if (cachedUrls.has(cleanUrl)) {
    return { matched: true, type: "exact_url", url: cleanUrl, domain };
  }

  // Also check without query params
  try {
    const originAndPath = (new URL(rawUrl).origin + new URL(rawUrl).pathname).toLowerCase().replace(/\/$/, "");
    if (cachedUrls.has(originAndPath)) {
      return { matched: true, type: "path_match", url: originAndPath, domain };
    }
  } catch {}

  if (domain && cachedDomains.has(domain)) {
    return { matched: true, type: "domain", url: cleanUrl, domain };
  }

  // 2. Real-time fallback lookup via Supabase for zero-day / newly added threats
  try {
    const queryUrl = `${SUPABASE_URL}/rest/v1/public_links?select=id,url,verdict,domain&verdict=ilike.phishing&domain=eq.${encodeURIComponent(
      domain
    )}&limit=1`;
    const res = await fetch(queryUrl, {
      headers: {
        apikey: SUPABASE_ANON_KEY,
        Authorization: `Bearer ${SUPABASE_ANON_KEY}`,
      },
    });

    if (res.ok) {
      const records = await res.json();
      if (records && records.length > 0) {
        // Add to local cache
        cachedDomains.add(domain);
        cachedUrls.add(cleanUrl);
        return { matched: true, type: "cloud_lookup", url: cleanUrl, domain };
      }
    }
  } catch (e) {
    console.debug("[ScanPhish] Cloud lookup skipped:", e);
  }

  return { matched: false };
}

// Real-Time Interception before page navigation happens
chrome.webNavigation.onBeforeNavigate.addListener(async (details) => {
  // Only intercept main frame navigation (frameId === 0)
  if (details.frameId !== 0) return;

  const rawUrl = details.url;

  // Ignore internal/safe schemes
  if (
    !rawUrl ||
    rawUrl.startsWith("chrome://") ||
    rawUrl.startsWith("edge://") ||
    rawUrl.startsWith("about:") ||
    rawUrl.startsWith("chrome-extension://") ||
    rawUrl.startsWith("file://") ||
    rawUrl.startsWith("devtools://") ||
    rawUrl.includes("localhost") ||
    rawUrl.includes("127.0.0.1")
  ) {
    return;
  }

  // Check if protection is turned on
  const localSettings = await chrome.storage.local.get(["protectionEnabled", "whitelistedUrls"]);
  if (localSettings.protectionEnabled === false) return;

  // Check whitelist if any
  const whitelist = localSettings.whitelistedUrls || [];
  if (whitelist.includes(normalizeUrl(rawUrl))) return;

  const result = await checkIsPhishing(rawUrl);

  if (result.matched) {
    console.warn(`[ScanPhish BLOCKED] ${rawUrl} matched as phishing (${result.type})`);

    // Increment blocked counter
    const currentData = await chrome.storage.local.get(["totalBlocked"]);
    const newCount = (currentData.totalBlocked || 0) + 1;
    await chrome.storage.local.set({ totalBlocked: newCount });

    // Redirect the tab immediately to blocked.html warning page
    const blockedPageUrl = chrome.runtime.getURL("blocked.html") +
      `?url=${encodeURIComponent(rawUrl)}` +
      `&domain=${encodeURIComponent(result.domain || "")}` +
      `&reason=${encodeURIComponent(result.type)}`;

    chrome.tabs.update(details.tabId, { url: blockedPageUrl });
  }
});

// Periodic background sync every 15 minutes
chrome.alarms.create("syncThreatListAlarm", { periodInMinutes: 15 });
chrome.alarms.onAlarm.addListener((alarm) => {
  if (alarm.name === "syncThreatListAlarm") {
    syncThreatList();
  }
});

// Handle messages from popup or blocked page
chrome.runtime.onMessage.addListener((request, sender, sendResponse) => {
  if (request.action === "GET_STATUS") {
    chrome.storage.local.get(
      ["protectionEnabled", "totalBlocked", "threatCount", "lastSyncTime"],
      (res) => {
        sendResponse({
          protectionEnabled: res.protectionEnabled !== false,
          totalBlocked: res.totalBlocked || 0,
          threatCount: res.threatCount || cachedUrls.size,
          lastSyncTime: res.lastSyncTime || null,
        });
      }
    );
    return true; // async
  }

  if (request.action === "TOGGLE_PROTECTION") {
    const newState = !!request.enabled;
    chrome.storage.local.set({ protectionEnabled: newState }, () => {
      isProtectionEnabled = newState;
      sendResponse({ success: true, protectionEnabled: newState });
    });
    return true;
  }

  if (request.action === "SYNC_NOW") {
    syncThreatList().then((res) => sendResponse(res));
    return true;
  }

  if (request.action === "CHECK_URL") {
    checkIsPhishing(request.url).then((res) => sendResponse(res));
    return true;
  }

  if (request.action === "TEMPORARY_ALLOW") {
    // Temporarily allow URL by adding to whitelist
    chrome.storage.local.get(["whitelistedUrls"], (res) => {
      const list = res.whitelistedUrls || [];
      list.push(normalizeUrl(request.url));
      chrome.storage.local.set({ whitelistedUrls: list }, () => {
        sendResponse({ success: true });
      });
    });
    return true;
  }
});

