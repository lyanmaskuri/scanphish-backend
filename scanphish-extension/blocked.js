// Script for blocked.html

document.addEventListener("DOMContentLoaded", () => {
  const params = new URLSearchParams(window.location.search);
  const targetUrl = params.get("url") || "Tidak diketahui";
  const domain = params.get("domain") || "";

  const urlDisplay = document.getElementById("blockedUrl");
  if (urlDisplay) {
    urlDisplay.textContent = targetUrl;
  }

  // Go back button
  document.getElementById("btnGoBack").addEventListener("click", () => {
    if (window.history.length > 1) {
      window.history.back();
    } else {
      window.location.href = "https://www.google.com";
    }
  });

  // Open Web Dashboard
  document.getElementById("btnDashboard").addEventListener("click", () => {
    window.location.href = "https://scanphish-dashboard.vercel.app/";
  });

  // Report to Google Safe Browsing
  document.getElementById("btnReportGoogle").addEventListener("click", () => {
    const reportUrl = `https://safebrowsing.google.com/safebrowsing/report_phish/?url=${encodeURIComponent(
      targetUrl
    )}`;
    window.open(reportUrl, "_blank");
  });

  // Advanced toggle
  const toggleBtn = document.getElementById("toggleAdvanced");
  const advSection = document.getElementById("advancedSection");
  toggleBtn.addEventListener("click", () => {
    advSection.style.display =
      advSection.style.display === "block" ? "none" : "block";
  });

  // Proceed anyway (whitelist temporarily)
  document.getElementById("btnProceedAnyway").addEventListener("click", () => {
    if (
      confirm(
        "AMARAN KESELAMATAN:\nLaman web ini sangat berbahaya dan berpotensi mencuri kata laluan atau maklumat perbankan anda.\n\nAdakah anda pasti mahu meneruskan?"
      )
    ) {
      chrome.runtime.sendMessage(
        { action: "TEMPORARY_ALLOW", url: targetUrl },
        () => {
          window.location.href = targetUrl;
        }
      );
    }
  });
});

