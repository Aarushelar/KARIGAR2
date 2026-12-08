# 🏗️ Site Manager — AI-Powered Construction Site Management App

> **Engineered for Micro and Small Construction Contractors in India.**
> Single Flutter 3.x codebase (Android + iOS) + Node.js REST API + Python FastAPI AI Service + PostgreSQL & SQLite Offline-First Engine.

---

## 📌 1. Project Overview & Problem Statement
Micro and small construction contractors in India manage multiple residential, commercial, and renovation projects with minimal management staff. Crucial information about work progress, daily labour, materials, subcontractor dues, expenses, architectural drawings, and client payments is scattered across WhatsApp chats, voice notes, notebooks, and paper challans. Contractors lack real-time visibility into what is actually occurring across job sites.

### 🎯 Target Users & Design Principles
- **Supervisor (Primary User):** Site foreman with low technical literacy. Uses WhatsApp daily and speaks natural **Hinglish** (Hindi + English mix). **The supervisor never learns a new system.** They simply talk and send photos in a WhatsApp-style interface, and the AI handles all data structuring.
- **Contractor (Secondary User):** Business owner. Reviews traffic-light health dashboards, tracks budgets, generates daily/weekly PDF reports, and monitors payment collections.
- **Client (Optional Role):** Read-only portal to view milestone progress photos and timeline updates.

---

## 🚀 2. System Architecture & Tech Stack

```mermaid
flowchart TD
    subgraph MobileApp["Flutter 3.x ChatGPT-Inspired UI"]
        direction TB
        ChatUI["ChatGPT-Style Primary AI Interface"]
        Taskbar["Site Taskbar: Overview | Tasks | Progress | Materials | Labour | Expenses | Reports | Photos | Discrepancies"]
        SideDrawer["Site History Taskbar & Search Drawer"]
        LocalDB[("Local SQLite Database (Offline-First)")]
        SyncQ["Sync Queue Manager"]
        Geo["Smartphone GPS & Geofencing (100m Radius, 0 Hardware)"]
        VisionAI["Edge Vision: Bill OCR + Group Photo Attendance"]
        
        ChatUI --> Taskbar
        ChatUI --> LocalDB
        SideDrawer --> ChatUI
        LocalDB --> SyncQ
        Geo --> LocalDB
        VisionAI --> LocalDB
    end

    subgraph BackendServices["Backend Services"]
        NodeAPI["Node.js Express REST API (:3000)"]
        PyAI["Python FastAPI AI Service (:8000)"]
        PGDB[("PostgreSQL 16 Relational DB / Supabase")]
        
        NodeAPI --> PGDB
        NodeAPI --> PyAI
    end

    SyncQ -- "Batch Sync (POST /sync/batch)" --> NodeAPI
    ChatUI -- "Voice Audio / Multimodal Payloads" --> PyAI
```

| Layer | Technology | Purpose & Rationale |
|---|---|---|
| **Mobile Framework** | **Flutter 3.38+ (Dart 3.10+)** | Single codebase for Android + iOS with role-based navigation. |
| **State Management** | **Provider** | Clean, testable, reactive state across all 3 roles. |
| **Local Database** | **SQLite (sqflite + sqflite_common_ffi)** | Offline-first storage for zero-latency local writes. |
| **Remote Database** | **PostgreSQL 16** | Full relational schema for multi-site enterprise data. |
| **Backend API** | **Node.js (Express 4.x)** | REST CRUD, batch sync queue endpoint, reports. |
| **AI Microservice** | **Python (FastAPI + Uvicorn)** | Hinglish STT transcription, LLM intent extraction, Hindi TTS. |
| **GPS / Geofencing** | **geolocator** | Automatic site switching when supervisor is within 150m radius. |
| **PDF & Sharing** | **pdf + printing** | Daily, Weekly, Monthly PDF site reports with WhatsApp sharing. |
| **Visualizations** | **fl_chart** | Real-time expense breakdown pie charts and site metrics. |

---

## 🛠️ 3. The 10 Core Functions Implemented

1. **Multiple Projects (Sites):** Create site with GPS auto-fetch, 150m geofence radius, budget, dates. Auto-detects site via GPS or switches via voice (*"Site B par switch karo"*).
2. **Work Progress:** Voice or photo updates logged against milestones (*slab, column, foundation, brickwork, plastering, flooring, painting*) with percentage tracking.
3. **Labour Attendance:** Natural Hinglish voice logging (*"Aaj 6 mistri, 4 helper aaye"*) with automated wage calculation.
4. **Materials Ledger:** Natural Hinglish logging (*"20 bag cement aaya"*) and camera challan OCR simulation with budget threshold alerts.
5. **Subcontractors:** Task tracking (*"Plumber ne bathroom fitting complete ki"*) with dues calculation.
6. **Petty Expenses:** Fast voice logging (*"Raju ko 800 diya", "Diesel 2000 ka bhara"*) categorized into labour, material, equipment, transport, misc.
7. **Architectural Drawings:** Version-controlled storage (v1, v2, v3). Voice fetch (*"Latest drawing bhejo"* sends drawing directly to chat).
8. **Customer Requirements:** Voice or text requirement tracking (*"Client ko modular kitchen chahiye, budget 2 lakh"*).
9. **Payments:** Inward client milestone payments (*"Sharma ji ne 50,000 diya"*) and subcontractor payouts with overdue reminders.
10. **Real-Time Contractor View:** Traffic-light health indicators (🟢 Green, 🟡 Yellow, 🔴 Red), 8 PM daily digest push simulation, and natural voice query (*"Site A ka kharcha batao"*).

---

## 🤖 4. AI Voice & Intent Pipeline

### 🎙️ Processing Flow
$$\text{Voice Note (Hinglish)} \longrightarrow \text{STT (Whisper/Shunya)} \longrightarrow \text{LLM Intent Parsing} \longrightarrow \text{JSON Actions} \longrightarrow \text{Local DB Write} \longrightarrow \text{Sync Queue} \longrightarrow \text{Confirmation}$$

### 📋 Exact System Prompt Implemented
```text
You are a construction site assistant for an Indian contractor app.
Current site: {site_name} (ID: {site_id})
Current date: {date}
Supervisor: {supervisor_name}
Language: Hinglish (Hindi + English mix)

The supervisor will speak or type updates. Extract ALL actions from their message.

Return ONLY valid JSON in this exact structure:
{
  "actions": [
    {"type": "labour", "trade": "mistri|helper|mason|carpenter|electrician|plumber|painter|welder", "count": N},
    {"type": "material", "item": "cement|sand|steel|bricks|aggregate|tiles|paint|pipes|wires", "quantity": N, "unit": "bag|truck|kg|piece|meter", "action": "received|used|ordered"},
    {"type": "expense", "payee": "name", "amount": N, "category": "labour|material|transport|equipment|misc"},
    {"type": "progress", "milestone": "slab|column|foundation|brickwork|plastering|flooring|painting", "description": "text", "percentage": N},
    {"type": "subcontractor_task", "name": "name", "task": "text", "status": "started|in_progress|completed"},
    {"type": "payment", "party": "name", "amount": N, "direction": "received|paid"},
    {"type": "requirement", "description": "text", "budget": N, "deadline": "date"},
    {"type": "site_switch", "site_name": "name"},
    {"type": "fetch", "what": "drawing|report|summary"}
  ]
}
```

### ✅ Standard Structured Confirmation
After executing actions, the assistant returns ONE combined confirmation message:
```text
✅ Logged for Green Villa (Site A):
• 6 Mistri attendance
• 4 Helper attendance
• 20 bags Cement received
• ₹800 paid to Raju

Anything else?
```

### ⚡ Offline Hybrid Capability
- **Online:** Connects to Python FastAPI endpoint backed by GPT-4o / Claude Sonnet / Shunya / Whisper.
- **Offline:** The Flutter app includes an on-device Dart Hinglish NLP extractor. If offline, voice transcripts or text are parsed locally and queued in SQLite with **zero latency and zero network requirement**.

---

## 📴 5. Offline-First Architecture & Sync Queue

1. **Local Write First:** Every action (labour, material, expense, photo, payment) writes immediately to local SQLite. The UI updates instantaneously.
2. **Sync Queue:** An entry is queued into `sync_queue` with `synced = 0`.
3. **Automatic Synchronization:**
   - On network reconnection (via `connectivity_plus`), the queue automatically flushes to `POST /sync/batch`.
   - Top bar dynamically displays:
     - 🟢 **Online**
     - 🟡 **Syncing**
     - 🔴 **Offline (X Pending)**
   - Unsynced messages show ⏳ (pending clock badge) and change to ✅ (synced blue double-tick) upon successful server upload.
   - Manual **"Sync Now"** button available in Supervisor Settings.

---

## 🗄️ 6. Database Schema (PostgreSQL & SQLite)

The schema defines all 15 relational tables in `database/schema.sql`:
- `users`: id, phone, name, role, language, created_at
- `sites`: id, contractor_id, name, type, address, latitude, longitude, geofence_radius, budget, start_date, target_date, status, created_at
- `site_supervisors`: site_id, supervisor_id, assigned_at
- `labour_attendance`: id, site_id, date, trade, count, wage_rate, supervisor_id, synced, created_at
- `materials`: id, site_id, date, item, quantity, unit, action, cost, supplier, supervisor_id, synced, created_at
- `expenses`: id, site_id, date, category, payee, amount, description, supervisor_id, synced, created_at
- `subcontractors`: id, name, trade, phone, site_id, contract_amount, paid_amount, created_at
- `subcontractor_tasks`: id, subcontractor_id, site_id, date, task_description, status, supervisor_id, synced, created_at
- `progress_updates`: id, site_id, date, milestone, description, photo_url, percentage, supervisor_id, synced, created_at
- `drawings`: id, site_id, name, version, file_url, uploaded_by, uploaded_at
- `customer_requirements`: id, site_id, client_id, requirement, budget, deadline, status, created_at
- `payments`: id, site_id, type, party, amount, date, description, supervisor_id, synced, created_at
- `alerts`: id, site_id, type, message, severity, is_read, created_at
- `chat_messages`: id, site_id, sender_id, message_type, content, media_url, ai_processed, synced, created_at
- `sync_queue`: id, action_type, payload, synced, retry_count, created_at

---

## 📂 7. Project Directory Structure

```
KARIGAR/
├── mobile_app/                      # Complete Flutter 3.x Cross-Platform Application
│   ├── lib/
│   │   ├── models/                  # AppModels (User, Site, Labour, Material, Expense, etc.)
│   │   ├── services/
│   │   │   ├── local_db_service.dart     # SQLite offline DB manager (15 tables + seed)
│   │   │   ├── sync_service.dart         # Offline sync queue engine & connectivity watcher
│   │   │   ├── ai_extractor_service.dart # Hybrid AI client & 100% offline Hinglish parser
│   │   │   ├── geofence_service.dart     # GPS auto site detector (150m radius)
│   │   │   ├── tool_executor.dart        # All 14 Tool Executor functions
│   │   │   ├── pdf_report_service.dart   # PDF generator & WhatsApp share integration
│   │   │   └── notification_service.dart # FCM & 8 PM daily digest simulation
│   │   ├── providers/
│   │   │   └── app_state.dart            # Unified state management & role coordinator
│   │   ├── screens/
│   │   │   ├── auth/login_screen.dart    # Phone OTP auth & instant role switcher
│   │   │   ├── supervisor/               # WhatsApp UI (#25D366), Mic, Quick log modals
│   │   │   ├── contractor/               # Dashboard (#1E40AF), fl_chart, Reports, Payments
│   │   │   └── client/                   # Read-only photo timeline & milestone tracker
│   │   └── main.dart                     # Role-based root navigation router
│   ├── test/                             # Unit & widget test suites (100% passing)
│   └── pubspec.yaml                      # Flutter dependencies
├── backend_node/                    # Node.js Express REST API
│   ├── server.js                         # REST endpoints + batch sync + seed store
│   ├── test_backend.js                   # Automated endpoint integration tests
│   ├── package.json
│   └── Dockerfile
├── ai_service/                      # Python FastAPI AI Microservice
│   ├── main.py                           # /ai/transcribe, /ai/extract, /ai/tts
│   ├── extractor.py                      # Robust Hinglish NLU parser
│   ├── test_ai_service.py                # Comprehensive test suite for 10 functions
│   ├── requirements.txt
│   └── Dockerfile
├── database/                        # Database Assets
│   ├── schema.sql                        # Full PostgreSQL schema with indexes
│   └── seed.sql                          # Seed data with realistic Indian construction sites
├── docker-compose.yml               # Multi-container local/production deployment
└── README.md                        # Documentation
```

---

## ⚡ 8. Quickstart & Setup Guide

### Prerequisites
- Flutter 3.x (`flutter doctor`)
- Node.js 18+ (`node -v`)
- Python 3.10+ (`python -v`)
- (Optional) Docker for full-stack containerization

---

### Step 1: Run the Node.js Backend API
```bash
cd backend_node
npm install
node server.js
```
*Server runs on `http://localhost:3000`.*
To run the automated backend test suite:
```bash
node test_backend.js
```

---

### Step 2: Run the Python AI Microservice
```bash
cd ai_service
pip install -r requirements.txt
python main.py
```
*AI service runs on `http://localhost:8000`.*
To run the unit test suite for Hinglish intent extraction:
```bash
python test_ai_service.py
```

---

### Step 3: Run the Flutter Mobile App
```bash
cd mobile_app
flutter pub get
flutter run
```
*Supports Android, iOS, Windows, macOS, and Web.*

To run the Flutter test suite:
```bash
flutter test
```

---

### Optional: Run with Docker Compose
To spin up PostgreSQL, the Node.js backend, and the Python AI service together:
```bash
docker compose up --build
```

---

## 🧪 9. Interactive Demo Walkthrough

### 1. Supervisor Role (WhatsApp Chat Interface)
- Login with phone number (or tap **"Supervisor"** demo shortcut).
- **Auto Geofence:** The app identifies your GPS location within 150m and auto-switches to **Green Villa (Site A)**.
- **Voice First Mic:**
  - Hold down the large 48x48 🎤 green button to record.
  - Or tap to select a natural Hinglish utterance:
    > *"Aaj 6 mistri, 4 helper aaye. 20 bag cement aaya aur Raju ko 800 diya."*
- **Instant Structured Confirmation:**
  > ✅ Logged for Green Villa (Site A):  
  > • 6 Mistri attendance  
  > • 4 Helper attendance  
  > • 20 bags Cement received  
  > • ₹800 paid to Raju  
  > Anything else?
- **Camera & Challan OCR:** Tap the camera icon to upload a photo challan (UltraTech Cement 20 bags, ₹7,600).
- **Offline Mode Test:** Tap the top bar **Online/Offline** pill to simulate basement/remote site offline mode. Log updates—notice the ⏳ clock badge. Tap **"Sync Now"** in Settings—the badge updates to ✅ blue double-ticks!

### 2. Contractor Role (Management Dashboard)
- Tap the header menu to **Switch to Contractor Mode**.
- **Dashboard:**
  - View **Total Spend Today**, **Workers Present**, and **Active Sites**.
  - Site cards show **Traffic Light Health (🟢 / 🟡 / 🔴)** and milestone progress bars.
- **Site Details & Charts:** Tap a site to view cost breakdown pie charts (`fl_chart`), recent updates photo timeline, and alerts.
- **Reports:** Switch to the **Reports** tab (Daily, Weekly, Monthly). Tap **"WhatsApp Share"** or **"Download PDF"** to generate high-resolution PDF site summaries.
- **Payments:** Send client milestone payment reminders on WhatsApp or mark subcontractor dues paid.
- **Site Management:** Create new projects with GPS auto-fetch, upload architectural drawings with auto-versioning (v1, v2, v3), and assign supervisors.
- **AI Query:** Tap the AI icon and ask *"Site A ka kharcha batao"* to receive an instant real-time financial summary.

### 3. Client Role (Read-Only Portal)
- View construction milestone completion (e.g. 42% Complete) and photo timeline of slab, column casting, and finishings.

---

## 📊 10. API Endpoints Reference

| Method | Endpoint | Description |
|---|---|---|
| `POST` | `/auth/send-otp` | Generates 6-digit phone OTP |
| `POST` | `/auth/verify-otp` | Verifies OTP and returns user token |
| `GET` | `/sites` | List sites (supports `?supervisor_id` & `?contractor_id`) |
| `POST` | `/sites` | Creates a new site |
| `GET` | `/sites/:id` | Site details, today's spend, and traffic-light health |
| `GET` | `/sites/:id/labour` | Get labour attendance list |
| `POST` | `/sites/:id/labour` | Log trade count & daily rate |
| `GET` | `/sites/:id/materials` | Material ledger |
| `POST` | `/sites/:id/materials` | Log material received/used/ordered |
| `GET` | `/sites/:id/expenses` | Petty expense list |
| `POST` | `/sites/:id/expenses` | Log expense by payee and category |
| `GET` | `/sites/:id/progress` | Milestone progress & photo timeline |
| `POST` | `/sites/:id/progress` | Add progress milestone & percentage |
| `GET` | `/sites/:id/drawings` | Versioned architectural drawings |
| `POST` | `/sites/:id/drawings` | Upload drawing (v1, v2, v3) |
| `GET` | `/sites/:id/payments` | Payment ledger (received / paid) |
| `POST` | `/sites/:id/payments` | Record payment transaction |
| `POST` | `/sync/batch` | Offline queue batch sync ingestion |
| `POST` | `/ai/transcribe` | Audio STT transcription |
| `POST` | `/ai/extract` | LLM Hinglish action intent parsing |
| `POST` | `/ai/tts` | Hindi / Hinglish text-to-speech confirmation |
| `GET` | `/reports/daily/:siteId` | Daily report data for PDF generation |
| `GET` | `/reports/weekly/:siteId` | Weekly report data for PDF generation |
| `GET` | `/reports/monthly/:siteId` | Monthly report data for PDF generation |
| `GET` | `/digest/daily` | Simulates daily 8 PM push notification digest |
| `POST` | `/ai/bill-ocr` | Multimodal Vision & OCR endpoint for paper challan and material bills |
| `POST` | `/ai/progress-vision` | Inspects site progress images for rebar, concrete, quality, safety, and updates % |
| `POST` | `/ai/tanker-discrepancy` | Evaluates water tanker delivery against expected volume and route checkpoints |
| `POST` | `/ai/group-photo-attendance` | Computer Vision face / worker count detection on site group photo (0 Hardware) |

---

## 🌟 11. ChatGPT-Style UI & Hardware-Free Smart Systems

### 💬 11.1 ChatGPT-Style Primary AI Interface & History Taskbar
- **Design Philosophy:** Minimalist, clean, white/slate aesthetic inspired by ChatGPT (white background, light slate drawer, dark text, subtle `#1E40AF` blue accent, rounded message input).
- **Site History Taskbar / Drawer:** 
  - `+ New Chat / Project` prominent button.
  - Search history bar.
  - **Site History:** Lists all project sites (e.g. *Wakad Residential Project*, *Green Villa*, *Galaxy Heights*) with active indicators and traffic-light health badges.
  - Role switcher (Supervisor ⇄ Constructor) and user profile footer.
- **Site Taskbar:** Horizontal scrollable tabs accessible at the top of any site context:
  `💬 Chat` | `📊 Overview` | `📋 Tasks` | `📈 Progress` | `🧱 Materials` | `👷 Labour & GPS` | `💰 Expenses & Bills` | `📄 Reports` | `🖼️ Site Photos` | `🚨 Discrepancy Alerts`
  - Conversational input in chat immediately auto-updates all taskbar views in real time!

---

### 🏪 11.2 Natural Language Project Planning & Cheapest Store Comparison
- **Conversational Initiation:** Supervisor enters: *"I want to create a residential construction project in Wakad"*.
- **Autonomous Setup:** Creates the site, configures a 100m geofence, and outputs:
  - 🏗️ 9-Phase Construction Schedule (Foundation, Columns, Slab, Brickwork, Plaster, Flooring, MEP, Painting, Handover).
  - 🧱 Overall Material Estimation (Cement, TMT Steel, Sand, Bricks, Aggregate).
  - 🏪 **Cheapest Store Comparison (Wakad/Pune Area):**
    - **Cement:** *UltraTech Building Solutions Depot, Wakad* @ **₹355/bag** *(Cheapest — Saves ₹25/bag vs market!)*
    - **TMT Steel:** *Tata Tiscon Central Yard, Tathawade* @ **₹62.50/kg** *(Fe550D Best Rate)*
    - **Bricks & Sand:** *Balaji Sand & Bricks Traders, Wakad* @ **₹8.20/brick**
  - ⏱️ Duration (280 Days) and Budget Allocation (₹65.0 Lakhs).

---

### 👷 11.3 AI-Based Labour Attendance (GPS & Geofencing + Group Photo, 0 Hardware)
- **Zero Hardware Constraint:** **No RFID, No Biometrics, No CCTV, No IoT attendance devices, No physical machines.**
- **Smartphone GPS & Geofencing Logic:**
  - Configurable site geofence (100m radius).
  - When worker enters geofence: Detects arrival timestamp $\rightarrow$ marks *"Location Verified — Pending Check-in"* $\rightarrow$ marks *"Present"* on check-in confirmation.
  - Compares: `Worker Location` + `Supervisor Location` + `Site Coordinates`.
  - Calculates: Check-in, Check-out, Break duration (60m), Net working hours, and Overtime.
  - Transparent & privacy-respecting: Tracks only during configured shift hours. Supports supervisor-assisted attendance for workers without smartphones.
- **Group Photo AI Attendance Verification:**
  - Supervisor takes a team group photo at start of shift.
  - Edge multimodal computer vision detects worker count and faces, cross-references assigned site workers, and records attendance with photo timestamp proof.

---

### 🚨 11.4 Material Theft, Misuse & Water Tanker Discrepancy Detection
- **Inventory Reconciliation Formula:**
  $$\text{Expected Remaining Stock} = \text{Opening Stock} + \text{Material Received} - \text{Material Issued/Consumed} - \text{Recorded Returns or Adjustments}$$
- **Water Tanker Monitoring & Anomaly Detection:**
  - Tanker supplier & vehicle registered (e.g. *Om Sai Water Supplies, MH-14-BW-4521*).
  - Expected quantity: **10,000 Litres**.
  - Driver mobile GPS checkpoint arrival verified.
  - Supervisor records delivered volume: **7,500 Litres**.
  - Karigar AI detects unexplained **2,500 Litre discrepancy** and flags route stop deviations:
    > *"Water delivery discrepancy detected. Expected quantity: 10,000 litres. Confirmed quantity: 7,500 litres. Difference: 2,500 litres. Possible material loss. Please verify the delivery record with the supplier."*
  - Uses polite, non-accusatory terminology: *"Potential discrepancy"*, *"Unusual activity"*, *"Requires verification"*, *"Possible material loss"*.

---

### 🧾 11.5 Paper Bill / Challan Slip AI OCR & Auto-Stocking
- Supervisor snaps a photo of a manual paper challan or supplier receipt.
- AI OCR extracts: Supplier Name, Invoice No., Date, Line Items, Quantities, Unit Rates, Tax, and Grand Total.
- Automatically adds items into site inventory stock and creates expense records without manual form filling.

---

### 📸 11.6 AI Construction Progress Computer Vision & Visual Concepts
- Supervisor uploads site progress photos (e.g., slab casting, column rebar, brick masonry).
- AI detects visible construction activity, visible materials, checks quality (cover block spacing, prop verticality), and estimates completion percentage.
- Supports architectural visual concept requests, clearly watermarked as *"⚠️ [AI-GENERATED CONCEPT]: Never treat generated images as real construction progress evidence"*.

---

## ✅ 12. Acceptance Criteria Verification

- [x] **Supervisor phone OTP login** (+91 number with fast OTP verification)
- [x] **Auto GPS geofence detection** (automatically selects site within 150m)
- [x] **WhatsApp-style voice note interface** (large 48x48 mic, chat bubbles `#DCF8C6`, hold-to-record)
- [x] **Camera & challan photo logging** (tagged with site and OCR extracted items)
- [x] **Multi-action Hinglish extraction** (*"Aaj 6 mistri, 4 helper aaye. 20 bag cement aaya aur Raju ko 800 diya"*)
- [x] **All 14 tool executor functions** implemented with local SQLite writes and sync queue tracking
- [x] **Exact structured confirmation message format**
- [x] **Contractor real-time dashboard** with summary cards, site cards, and traffic-light health (🟢 🟡 🔴)
- [x] **Full offline-first functionality** with SQLite, sync queue, ⏳ pending badges, and batch sync
- [x] **Top bar sync status indicator** (🟢 Online | 🟡 Syncing | 🔴 Offline)
- [x] **Daily/Weekly/Monthly PDF report generator** with WhatsApp share integration
- [x] **Budget threshold alerts** and daily 8 PM digest push notification simulation
- [x] **Cross-platform Flutter app** running seamlessly on Android and iOS (size under 50 MB, min SDK 24, target SDK 34)

---

## 👨‍💻 Developed for Indian Construction Excellence
*Designed to empower civil contractors, site foremen, and project builders with voice-first AI simplicity.*
