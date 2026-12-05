# FixTrack — Device Repair Management & Tracking System

**FixTrack** is a full-stack device repair management platform that connects device owners (**Customers**) with local repair centers (**Repair Shops / Business**). It digitizes the entire repair lifecycle—from shop discovery and fault reporting to upfront cost estimates, booking confirmation, and live 5-stage repair tracking.

---

## Key Features

### Customer Side
- **Shop Discovery:** Browse and search registered repair shops with specializations, opening hours, and supported devices.
- **Repair Reporting:** Submit device repair requests and receive a unique tracking reference (`FIX-YYYYMMDD-XXXX`).
- **Digital Estimates:** Review upfront repair cost and turnaround time quotes, then accept or reject them.
- **Live 5-Stage Tracking:** Monitor real-time progress across `Received` → `Diagnosing` → `Repairing` → `Ready` → `Collected`.
- **In-App Notifications:** Receive instant alerts when estimates arrive or repair stages advance.

### Repair Shop (Business) Side
- **Shop Dashboard:** View live KPI metrics (`Total Requests`, `Pending Review`, `Active Repairs`, `Completed`).
- **Request Triage:** Inspect incoming customer fault descriptions and accept or reject requests.
- **Estimate Dispatch:** Send itemized repair cost, estimated completion time, and technician notes.
- **Forward-Only Status Updates:** Advance repair stages sequentially with automatic timestamped audit history and customer notifications.

---

## Tech Stack

| Layer | Technologies |
| :--- | :--- |
| **Frontend** | Flutter, Dart, Material 3, `http` package |
| **Backend** | Node.js, Express.js, `mssql`, `jsonwebtoken` (JWT), `bcryptjs`, `dotenv` |
| **Database** | Microsoft SQL Server Express (`FixTrackDB`) |
| **Tools & QA** | SQL Server Management Studio (SSMS), Postman, Figma, Git & GitHub |

---

## Project Architecture

```text
FixTrack/
├── frontend/                     # Flutter mobile & web application
│   └── lib/
│       ├── models/               # Data models
│       ├── screens/              # Auth, Customer, Business & Shared UI screens
│       ├── services/             # AppService (state) & ApiService (HTTP client)
│       ├── theme/                # Central Material 3 theme & colors
│       └── widgets/              # Reusable UI components
│
└── backend/
    ├── backend/                  # Node.js / Express REST API (4-layer architecture)
    │   ├── server.js             # Entry point
    │   └── src/
    │       ├── config/           # SQL Server connection pool (database.js)
    │       ├── routes/           # 7 REST route modules
    │       ├── controllers/      # Request validation & response handling
    │       ├── services/         # Business logic & state rules
    │       ├── repositories/     # Parameterized SQL queries & stored procedures
    │       └── middleware/       # JWT authentication & RBAC authorization
    │
    └── database/                 # MS SQL Server scripts for FixTrackDB
        ├── 01_setup/             # Database & fixtrack_api login creation
        ├── 02_schema/            # 7 normalized tables & indexes
        ├── 03_programmability/   # 4 transactional stored procedures & 2 views
        ├── 04_seed_data/         # Sample data
        └── 05_reset_and_maintenance/ # Clean reset script
```

---

## Getting Started

### 1. Database Setup (MS SQL Server)
1. Open **SQL Server Management Studio (SSMS)** and connect to your local SQL Server instance.
2. Execute the SQL scripts inside `backend/database/` in order:
   - `01_setup/` — Creates `FixTrackDB` and the `fixtrack_api` database user.
   - `02_schema/` — Creates all 7 normalized tables and indexes.
   - `03_programmability/` — Creates the stored procedures (`sp_CreateRepairRequest`, `sp_SendEstimate`, `sp_AcceptEstimate`, `sp_UpdateRepairStatus`) and dashboard views.
   - `04_seed_data/` — Populates initial sample shops, users, and repair records.

### 2. Backend Setup (Node.js & Express)
1. Navigate to the backend folder and install dependencies:
   ```bash
   cd backend/backend
   npm install
   ```
2. Create a `.env` file in `backend/backend/` (based on `.env.example`) with your SQL Server credentials and JWT secret:
   ```env
   PORT=5000
   DB_SERVER=localhost
   DB_NAME=FixTrackDB
   DB_USER=fixtrack_api
   DB_PASSWORD=your_password
   JWT_SECRET=your_jwt_secret
   ```
3. Start the API server:
   ```bash
   npm start
   ```

### 3. Frontend Setup (Flutter)
1. Navigate to the Flutter app directory and install packages:
   ```bash
   cd frontend
   flutter pub get
   ```
2. Configure the backend URL in `frontend/lib/services/api_service.dart`:
   ```dart
   // Leave empty for localhost / Android emulator (10.0.2.2:5000/api),
   // or set your LAN IP / ngrok URL for physical device testing:
   static const String customBaseUrl = '';
   ```
3. Run the application:
   ```bash
   flutter run
   ```

---

## API Endpoints Overview

| Module | Base Path | Key Operations |
| :--- | :--- | :--- |
| **Auth** | `/api/auth` | Register (`Customer` / `Business`), Login (JWT), Current User Profile |
| **Shops** | `/api/shops` | List all repair shops, view shop details, update shop profile |
| **Requests** | `/api/requests` | Submit repair request, view customer/shop requests, accept or reject request |
| **Estimates** | `/api/estimates` | Send cost/time quote (`Business`), accept or reject estimate (`Customer`) |
| **Bookings** | `/api/bookings` | View active/completed bookings, advance repair status forward (`Business`) |
| **Notifications** | `/api/notifications` | Fetch user alerts, mark single or all notifications as read |
| **Dashboard** | `/api/dashboard` | Role-based KPI summaries powered by SQL views |

---

## Quality Assurance & Validation Summary

End-to-end functional and negative validation testing was executed across Flutter, Express, and `FixTrackDB`:

| Test Category | IDs Covered | Result |
| :--- | :--- | :--- |
| **Login & Registration Validations** | `VAL-01` – `VAL-15` | 15 / 15 PASS |
| **Repair Request, Estimate & Status Validations** | `VAL-16` – `VAL-27` | 12 / 12 PASS |
| **Security, JWT & Role-Based Access Control** | `VAL-28` – `VAL-31` | 4 / 4 PASS |
| **Core End-to-End Workflows** | `FLOW-01` – `FLOW-06` | 6 / 6 PASS |
| **Total Executed** | **37 Test Cases** | **100% PASS** |

---

## Team Contributions

- **Himal Adhikari — Backend Development:** Designed and built the 4-layer Node.js/Express REST API, JWT authentication, role-based access control, MS SQL Server integration with parameterized queries, stored procedures, and dashboard views, plus Postman API verification.
- **Adarsha Chaulagai — Frontend Development:** Built the cross-platform Flutter application covering all Customer and Repair Shop screens, layered state/API architecture (`Screens → AppService → ApiService → Models`), form validation, and live status UI.
- **Database & QA Lead — Database Architecture & Testing:** Designed the `FixTrackDB` relational schema, normalization, stored procedures, and seed scripts, and executed full end-to-end and negative validation testing (`VAL-01` to `VAL-31`).
