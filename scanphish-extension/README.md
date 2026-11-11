# ScanPhish - Real-Time Phishing Protection (Browser Extension)
**Manifest V3 Extension for Google Chrome & Microsoft Edge**

Pelanjutan pelayar (*Browser Extension*) rasmi untuk projek **ScanPhish** yang menyekat akses ke pautan penipuan (*phishing*) secara masa-nyata di laptop/komputer.

---

## 🚀 Ciri-Ciri Utama:
1. **Real-Time URL Interception**: Memintas pautan berbahaya sebelum pelayar sempat membukanya.
2. **Skrin Sekatan Khas (`blocked.html`)**: Memaparkan amaran keselamatan merah jika pautan tersenarai sebagai Phishing.
3. **Penyelarasan Awan Automatik (Supabase Real-Time)**: Bersambung terus ke pangkalan data ancaman siber ScanPhish untuk mendapatkan senarai terkini secara langsung.
4. **Popup Interaktif**:
   * Suis buka/tutup perlindungan (*Real-Time Protection Toggle*).
   * Statistik ancaman awan dan jumlah laman disekat di laptop ini.
   * Pengimbas URL pantas (*Quick URL Scanner*).
   * Butang pintas ke Papan Pemuka Web (*Web Dashboard*).
5. **Lapor ke Google Safe Browsing**: Integrasi terus untuk memperkukuh keselamatan global.

---

## 🛠️ Cara Memasang (Install) ke Google Chrome / Microsoft Edge:

Hanya perlukan **3 langkah mudah**:

### Langkah 1: Buka Halaman Extensions di Pelayar Anda
* Buka **Google Chrome** dan taip di palang carian:
  ```text
  chrome://extensions
  ```
  *(Atau untuk **Microsoft Edge**: `edge://extensions`)*

### Langkah 2: Hidupkan Developer Mode
* Di sudut atas kanan halaman tersebut, aktifkan butang suis **"Developer mode"** (Mod Pembangun).

### Langkah 3: Muatkan Extension (Load Unpacked)
* Klik butang **"Load unpacked"** di sudut atas kiri.
* Pilih folder ini di komputer anda:
  ```text
  C:\Users\user\Documents\ScanPhish\scanphish-backend-upload\scanphish-extension
  ```
* **Siap!** Anda akan melihat ikon perisai ScanPhish muncul di bahagian atas pelayar anda. Pin ikon tersebut ke toolbar untuk memudahkan demonstrasi.

---

## 🧪 Cara Uji Sekatan (Demo untuk FYP):
1. Pastikan extension aktif.
2. Cuba buka mana-mana pautan phishing yang tersenarai di Papan Pemuka Web ScanPhish (`https://scanphish-dashboard.vercel.app/`).
3. Anda akan melihat pelayar secara automatik membatalkan pautan tersebut dan memaparkan skrin amaran merah: **"Akses Disekat: Laman Web Phishing"**!

