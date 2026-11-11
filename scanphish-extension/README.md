# ScanPhish - Real-Time Phishing Protection (Browser Extension)
**Manifest V3 Extension for Google Chrome & Microsoft Edge**

Official browser extension for the **ScanPhish** cybersecurity project that actively intercepts and blocks fraudulent phishing URLs in real time across desktop and laptop browsers.

---

## 🚀 Key Features:

1. **Real-Time URL Interception**: Intercepts and terminates malicious navigations before the browser downloads or executes untrusted web pages.
2. **Native Warning Page (`blocked.html`)**: Displays a clean, native browser security warning screen (*"Deceptive site ahead"*) whenever a verified phishing threat is accessed.
3. **Automated Cloud Threat Sync (Supabase Real-Time)**: Seamlessly connects to the ScanPhish central threat intelligence database to retrieve crowdsourced blacklists on the fly.
4. **Interactive Extension Popup**:
   * **Real-Time Protection Toggle**: Easily switch active defense on or off.
   * **Threat Metrics**: Live count of global cloud threats and total links blocked on the local machine.
   * **Quick URL Scanner**: Instantly check any link without navigating to it.
   * **One-Click Access**: Direct shortcut to the live ScanPhish Web Dashboard.
5. **Google Safe Browsing Integration**: Direct pre-filled threat submission to escalate malicious links for global browser-level blacklisting.

---

## 🛠️ How to Install in Google Chrome / Microsoft Edge:

Installation takes only **3 simple steps**:

### Step 1: Open the Extensions Page
* In **Google Chrome**, navigate to:
  ```text
  chrome://extensions
  ```
  *(Or in **Microsoft Edge**: `edge://extensions`)*

### Step 2: Enable Developer Mode
* In the top-right corner of the Extensions page, toggle on the **"Developer mode"** switch.

### Step 3: Load the Unpacked Extension
* Click the **"Load unpacked"** button in the top-left menu.
* Select the `scanphish-extension` directory from your cloned repository:
  ```text
  C:\Users\user\Documents\ScanPhish\scanphish-backend-upload\scanphish-extension
  ```
* **Done!** The ScanPhish shield icon will appear in your browser toolbar. Pin the extension to your toolbar for quick access during demonstrations.

---

## 🧪 How to Test & Demonstrate:
1. Ensure the ScanPhish extension is toggled **Active**.
2. Visit the live [ScanPhish Web Dashboard](https://scanphish-dashboard.vercel.app/) and copy any verified `PHISHING` link.
3. Open a new browser tab, paste the link into the address bar, and press **Enter**.
4. The browser will immediately abort the connection and present the official **"Deceptive site ahead"** warning screen.
5. Open the extension popup to see the **"Blocked on PC"** counter increment automatically.
