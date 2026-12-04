# 🛠️ UstaadAI — AI-Inspected Skilled Trades & Fair-Bidding Platform

> *"inDrive for Pakistan's Individual Skilled Workers: Empowering 46 Blue-Collar Crafts with Zero Middlemen, Urdu Voice Accessibility, and Gemini AI Fair-Pricing."*

[![Render - Backend Live](https://img.shields.io/badge/Render-Backend%20Live-brightgreen?style=for-the-badge&logo=render)](https://ustaadai-backend.onrender.com/api/health)
[![Google Gemini - 3.8 Flash & TTS](https://img.shields.io/badge/Google%20Gemini-3.8%20Flash%20%7C%20TTS-4285F4?style=for-the-badge&logo=google)](https://ai.google.dev)
[![Flutter - 3.47 | Dart 3](https://img.shields.io/badge/Flutter-3.47%20%7C%20Dart%203-02569B?style=for-the-badge&logo=flutter)](https://flutter.dev)
[![FastAPI - Python 3.12](https://img.shields.io/badge/FastAPI-Python%203.12-009688?style=for-the-badge&logo=fastapi)](https://fastapi.tiangolo.com)
[![DevFest Pakistan 2026](https://img.shields.io/badge/DevFest%20Pakistan%202026-Agents%20of%20Change-006B3F?style=for-the-badge)](#)

---

## 🌟 The Reality & The Mission

Pakistan's home-repair and daily-wage labor economy (*plumbers, electricians, mistris, mechanics, cleaners, tailors, drivers*) is broken on both sides:
1. **Price Gouging & Fake *Kacha Parchi* Bills:** Homeowners lack technical knowledge and routinely face inflated mid-job upsells and marked-up handwritten hardware receipts.
2. **Literacy & English Barriers:** Millions of skilled *karigars* cannot fill complex English forms or showcase verified past work.
3. **Agency Middlemen & Commission Cuts:** Registered agencies list 20+ services under one number, taking heavy cuts while underpaying actual tradespeople.
4. **Zero Accountability:** No pre-job safety guidance, no fair PKR pricing benchmark, and no post-repair warranty.

### 💡 The Solution: UstaadAI
**UstaadAI** rebuilds Pakistan's skilled-trades marketplace strictly for **individual workers** by combining an **inDrive-style open bidding marketplace** with **Google Gemini (`gemini-3.8-flash` & `gemini-3.8-flash-lite-tts`)** multimodal vision, Google Search price grounding, and soft-feminine bilingual **English & Urdu** voice agents.

---

## 🌐 Live Cloud Infrastructure

| Service | Public Address | Status |
|---|---|---|
| **24/7 FastAPI + Gemini Backend** | https://ustaadai-backend.onrender.com | 🟢 Live |
| **System Health & Gemini Status** | https://ustaadai-backend.onrender.com/api/health | 🟢 200 OK |
| **GitHub Repository** | https://github.com/BinarySerenity-XAE/USTAAD-AI | 🟢 Public |

---

## 🚀 Key Feature Suite

### 1. 👤 Customer Experience
- **7 Categories / 46 Individual Pakistani Trades:** Browse & filter *Construction & Masonry*, *Appliances & Solar*, *Household & Domestic*, *Automotive*, *Transport & Loading*, *Tailoring & Grooming*, and *Industrial & Workshop* trades in **English or Urdu**.
- **Live Google Maps with Static Worker Pins:** View nearby verified *karigars* pinned on the map to gauge distance & ETA, and leave demand pins on the map to be fulfilled later in the day with zero real-time GPS lag.
- **Multimodal Fault Intake & Emergency Shut-Off Copilot:** Snap/upload a fault photo + text or voice description (English/Urdu) → `gemini-3.8-flash` outputs immediate electrical/water hazard shut-off steps and a fair **PKR** starting bid grounded in local hardware rates.
- **Uber / inDrive Service Tiers & Live Bargaining:** Choose **Economy (Budget)**, **Moderate (Balanced)**, or **Master (Top Rated)**; receive live bids with AI Matchmaker badges (`Best Value`, `Fastest Arrival`, `Master Specialist`); **Accept**, **Bargain (Counter-Offer)**, or **Decline**.
- **AI Internet Item Price Verifier & *Kacha Parchi* Auditor:** Uses Gemini + **Google Search grounding** + `pakistan-rates.json` to verify prices of hardware items the *karigar* is bringing and flag overcharging on handwritten receipts or mid-job upsells.
- **Bilingual Chat, Wallet & 7-Day Digital Warranty Pass:** Deposit/withdraw in **Ustaad Wallet**, chat across English ↔ Urdu, and verify repair completion for a verifiable 7-day digital warranty card.

### 2. 🛠️ Skilled Person (*Karigar*) Experience (Accessibility & Inclusion)
- **Voice-First Bilingual Interface (EN ↔ اردو):** Switch languages on Login and Home screens; listen to incoming job demands in a **soft feminine voice** (`gemini-3.8-flash-lite-tts` / `Aoede`) with **Play / Pause / Resume** controls, and bid via English or Urdu voice input.
- **Live Google Maps Customer Demand Pins:** Switch **Online** to view live customer demand pins on Google Maps and bargain directly with a **Bring Items** toggle.
- **Dynamic Skills & Tier Management:** Update service tier (`Economy` / `Moderate` / `Master`) and manage skills right from the dashboard.
- **Ustaad Wallet & Tool Rewards Coins:** Earn **+50 Ustaad Coins** per verified completed job and redeem coins to unlock physical tools (*Insulated Tool Kit*, *Digital Clamp Meter*, *PPR Welding Machine*).

### 3. 🛡️ Anti-Agency Guardrails (Individual Workers Only)
- **1 CNIC = 1 Person = Max 2 Skills:** CNIC & OTP verification UI + strict 2-skill cap prevents agencies from spamming 20 services under one phone number.
- **Face Selfie Required (No Logo Avatars):** Rejects company logos, shop banners, or promotional flyers.
- **Actual Tools / Past Work Photo Required:** Verifies real hands-on tradespeople during onboarding.

---

## 🥊 Traditional Agencies / Call-Centers vs. UstaadAI

| Feature Domain | Traditional Agencies / Middlemen | UstaadAI Platform |
|---|---|---|
| **Pricing Model** | Fixed inflated quotes & hidden commissions | inDrive-style fair PKR bidding + AI market range |
| **Parts / *Kacha Parchi*** | Unchecked handwritten bills | Gemini Vision + live Internet price verification |
| **Worker Accessibility** | English-heavy forms | 100% Bilingual EN/Urdu + soft-female voice TTS/STT |
| **Worker Authenticity** | Agencies & middlemen | 1 CNIC = Max 2 Skills + Face Selfie + Tools Photo |
| **Hazard Safety** | None before arrival | Instant AI Emergency Shut-Off Copilot |
| **Post-Job Trust** | Verbal promises | Before/After AI audit + 7-Day Digital Warranty |

---

## 🔑 Evaluation Credentials (Demo Accounts)

| Role | Name | Phone | Password | Trade / Tier |
|---|---|---|---|---|
| **Customer** | Ayesha Khan | `0300-1112233` | `demo123` | Gulberg III, Lahore |
| **Skilled Person** | Ustaad Aslam Plumber | `0321-4489102` | `demo123` | Plumbing • Master |
| **Skilled Person** | Ustaad Tariq Mehmood | `0300-2194812` | `demo123` | Electrical • Master |

---

## 📦 Release APK Packages (Dual-Track)

Both Android APKs connect directly to the live Render backend (`https://ustaadai-backend.onrender.com`):
- **`ustaad-ai-clean.apk`** (`DEMO_MODE=false`) — Clean production APK with pure real Sign-Up / Login (no Quick Demo shortcuts).
- **`ustaad-ai-demo.apk`** (`DEMO_MODE=true`) — Hackathon showcase APK with 1-tap Demo Login shortcuts for fast live judging.

---

## ⚙️ Setup & Running Locally

### 1. Backend (`backend/`)
```bash
cd backend
cp .env.example .env   # Add your GEMINI_API_KEY
pip install -r requirements.txt
uvicorn main:app --host 0.0.0.0 --port 8000
```

### 2. Flutter App (`app/`)
```bash
cd app
flutter pub get
flutter run -d edge
```

### 3. Build Dual-Track APKs
```bash
# Clean Production APK
flutter build apk --release --dart-define=DEMO_MODE=false --dart-define=API_BASE_URL=https://ustaadai-backend.onrender.com

# Judge Quick-Demo APK
flutter build apk --release --dart-define=DEMO_MODE=true --dart-define=API_BASE_URL=https://ustaadai-backend.onrender.com
```
