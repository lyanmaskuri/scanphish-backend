// Script for popup.html

document.addEventListener("DOMContentLoaded", () => {
  const toggleProtection = document.getElementById("toggleProtection");
  const statusBadge = document.getElementById("statusBadge");
  const statusText = document.getElementById("statusText");
  const threatCount = document.getElementById("threatCount");
  const totalBlocked = document.getElementById("totalBlocked");
  const urlInput = document.getElementById("urlInput");
  const btnCheck = document.getElementById("btnCheck");
  const scanResult = document.getElementById("scanResult");
  const btnOpenDashboard = document.getElementById("btnOpenDashboard");
  const btnSync = document.getElementById("btnSync");

  // Update UI with status
  function updateUI(status) {
    if (!status) return;

    const enabled = status.protectionEnabled !== false;
    toggleProtection.checked = enabled;

    if (enabled) {
      statusBadge.className = "status-pill";
      statusText.textContent = "Active";
    } else {
      statusBadge.className = "status-pill disabled";
      statusText.textContent = "Disabled";
    }

    if (threatCount) {
      threatCount.textContent = status.threatCount || 0;
    }
    if (totalBlocked) {
      totalBlocked.textContent = status.totalBlocked || 0;
    }
  }

  // Fetch initial status from background worker
  chrome.runtime.sendMessage({ action: "GET_STATUS" }, (res) => {
    updateUI(res);
  });

  // Toggle protection event
  toggleProtection.addEventListener("change", () => {
    const enabled = toggleProtection.checked;
    chrome.runtime.sendMessage(
      { action: "TOGGLE_PROTECTION", enabled },
      (res) => {
        if (res && res.success) {
          updateUI(res);
        }
      }
    );
  });

  // Check URL event
  btnCheck.addEventListener("click", () => {
    const rawUrl = (urlInput.value || "").trim();
    if (!rawUrl) {
      urlInput.focus();
      return;
    }

    btnCheck.disabled = true;
    btnCheck.textContent = "...";
    scanResult.style.display = "none";

    chrome.runtime.sendMessage(
      { action: "CHECK_URL", url: rawUrl },
      (res) => {
        btnCheck.disabled = false;
        btnCheck.textContent = "Scan";
        scanResult.style.display = "block";

        if (res && res.matched) {
          scanResult.className = "result-phish";
          scanResult.innerHTML = `⚠️ <strong>DANGER:</strong> Detected as Phishing link (${res.type})!`;
        } else {
          scanResult.className = "result-safe";
          scanResult.innerHTML = `✅ <strong>SAFE:</strong> No threat records detected.`;
        }
      }
    );
  });

  urlInput.addEventListener("keydown", (e) => {
    if (e.key === "Enter") {
      btnCheck.click();
    }
  });

  // Open Web Dashboard
  btnOpenDashboard.addEventListener("click", () => {
    chrome.tabs.create({ url: "https://scanphish-dashboard.vercel.app/" });
  });

  // Sync DB Now
  btnSync.addEventListener("click", () => {
    btnSync.textContent = "⏳ Syncing...";
    btnSync.disabled = true;

    chrome.runtime.sendMessage({ action: "SYNC_NOW" }, (res) => {
      btnSync.disabled = false;
      if (res && res.success) {
        btnSync.textContent = `✅ Synced (${res.count} threats)`;
        chrome.runtime.sendMessage({ action: "GET_STATUS" }, (status) => {
          updateUI(status);
        });
        setTimeout(() => {
          btnSync.textContent = "🔄 Sync Threat Database Now";
        }, 3000);
      } else {
        btnSync.textContent = "❌ Sync Failed";
        setTimeout(() => {
          btnSync.textContent = "🔄 Sync Threat Database Now";
        }, 3000);
      }
    });
  });
});
