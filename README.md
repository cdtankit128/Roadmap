# DUEBITS — Cross-Device Developer Roadmap & Companion Suite

**DUEBITS** is an open-source, cross-device **developer learning roadmap**, **study tracker**, and **phone-to-PC companion suite** built with **Flutter** and **Dart**. It combines a feature-rich Windows desktop study hub, an Android companion app, and a lightweight Dart Shelf sync & authentication server.

---

## Key Features

### 1. Desktop Study Hub (`duebits` — Flutter Windows)
- **Interactive Developer Roadmaps:** Structured learning paths covering DSA, Backend Engineering, DevOps, and Spring Boot interview preparation.
- **Active Recall & Quizzes:** Built-in flashcards, spaced-repetition recall, and MCQ reels for rapid interview prep.
- **YouTube Study Player & Video Intel:** Distraction-free YouTube learning mode with watch-time tracking and video notes.
- **Built-in Study Browser:** Integrated WebView browser with speed dial and ad-blocking support.
- **Security & Phone Auto-Unlock:** TOTP 2FA lock screen and HMAC-signed remote unlock via your paired Android phone.
- **OTA Updates:** Built-in desktop over-the-air update checker.

### 2. Android Companion App (`duebits_phone` — Flutter Android)
- **Remote PC Trackpad:** Control your Windows desktop cursor and gestures wirelessly from your phone.
- **One-Tap PC Unlock:** Approve desktop unlock requests securely over local Wi-Fi or a tunnel.
- **Mobile Roadmap & Sync:** Track your daily learning streaks and roadmap tasks on the go.
- **Music Player:** Built-in audio/music player with background playback support.
- **OTA APK Updates:** Automatic in-app update checking against the companion server.

### 3. Sync & Auth Server (`duebits_server` — Dart Shelf)
- **Cross-Device State Sync:** Syncs completed roadmap tasks, streaks, quiz progress, and watch history between desktop and mobile.
- **HMAC-SHA256 Pairing & Auth:** Secure device pairing and unlock request relay via REST + WebSockets.
- **Self-Hosted OTA Hosting:** Serves desktop ZIP and Android APK release builds directly.

---

## Tech Stack
- **Frontend:** Flutter (Windows Desktop & Android), Dart
- **Backend:** Dart, Shelf, Shelf Router, WebSockets (`shelf_web_socket`)
- **Security:** TOTP (`otp`), HMAC-SHA256 (`crypto`), QR Pairing (`qr_flutter`, `mobile_scanner`)

---

## Project Structure

```text
├── duebits/          # Flutter Windows desktop application
├── duebits_phone/    # Flutter Android companion application
└── duebits_server/   # Dart Shelf sync, auth & OTA server
```

---

## Getting Started

### 1. Run the Sync & Auth Server
```powershell
cd duebits_server
dart pub get
dart run bin/server.dart
```

### 2. Run the Desktop App (Windows)
```powershell
cd duebits
flutter pub get
flutter run -d windows
```

### 3. Run the Android Companion App
```powershell
cd duebits_phone
flutter pub get
flutter run
```

> Configure your server URL in each app's Settings (default local server: `http://localhost:8642`).
