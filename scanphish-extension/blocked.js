// Script for blocked.html (Clean Browser-Native Warning Style)

document.addEventListener("DOMContentLoaded", () => {
  const params = new URLSearchParams(window.location.search);
  const targetUrl = params.get("url") || "this website";

  const urlDisplay = document.getElementById("blockedUrl");
  if (urlDisplay) {
    urlDisplay.textContent = targetUrl;
  }

  // Go back to safety button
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

  // Toggle Details
  const toggleBtn = document.getElementById("toggleDetails");
  const detailsBox = document.getElementById("detailsBox");
  if (toggleBtn && detailsBox) {
    toggleBtn.addEventListener("click", () => {
      detailsBox.style.display =
        detailsBox.style.display === "block" ? "none" : "block";
    });
  }

  // Proceed anyway
  const proceedBtn = document.getElementById("btnProceedAnyway");
  if (proceedBtn) {
    proceedBtn.addEventListener("click", () => {
      if (
        confirm(
          "SECURITY WARNING:\nThis website is classified as hazardous and may attempt to steal your passwords or banking information.\n\nAre you sure you want to proceed?"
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
  }
});
