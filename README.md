FixTrack — Device Repair Management & Tracking SystemFixTrack is a full-stack device repair management platform that connects device owners (Customers) with local repair centers (Repair Shops / Business). It digitizes the entire repair lifecycle—from shop discovery and fault reporting to upfront cost estimates, booking confirmation, and live 5-stage repair tracking.Key FeaturesCustomer SideShop Discovery: Browse and search registered repair shops with specializations, opening hours, and supported devices.Repair Reporting: Submit device repair requests and receive a unique tracking reference (FIX-YYYYMMDD-XXXX).Digital Estimates: Review upfront repair cost and turnaround time quotes, then accept or reject them.Live 5-Stage Tracking: Monitor real-time progress across Received → Diagnosing → Repairing → Ready → Collected.In-App Notifications: Receive instant alerts when estimates arrive or repair stages advance.Repair Shop (Business) SideShop Dashboard: View live KPI metrics (Total Requests, Pending Review, Active Repairs, Completed).Request Triage: Inspect incoming customer fault descriptions and accept or reject requests.Estimate Dispatch: Send itemized repair cost, estimated completion time, and technician notes.Forward-Only Status Updates: Advance repair stages sequentially with automatic timestamped audit history and customer notifications.Tech StackLayerTechnologiesFrontendFlutter, Dart, Material 3, http packageBackendNode.js, Express.js, mssql, jsonwebtoken (JWT), bcryptjs, dotenvDatabaseMicrosoft SQL Server Express (FixTrackDB)Tools & QASQL Server Management Studio (SSMS), Postman, Figma, Git & GitHubProject ArchitectureFixTrack/
├── frontend/                   # Flutter mobile & web application
│   └── lib/
│       ├── models/             # Data models
│       ├── screens/            # Auth, Customer, Business & Shared UI screens
│       ├── services/           # AppService (state) & ApiService (HTTP client)
│       ├── theme/              # Central Material 3 theme
│       └── widgets/            # Reusable UI components
│
└── backend/
    ├── backend/                # Node.js / Express REST API (4-layer architecture)
    │   ├── server.js           # Entry point
    │   └── src/
    │       ├── config/         # SQL Server connection pool (database.js)
    │       ├── routes/         # 7 REST route modules (22 endpoints)
    │       ├── controllers/    # Request validation & response handling
    │       ├── services/       # Business logic & state rules
    │       ├── repositories/   # Parameterized SQL queries & stored procedures
    │       └── middleware/     # JWT authentication & RBAC authorization
    │
    └── database/               # MS SQL Server scripts for FixTrackDB
        ├── 01_setup/           # Database & fixtrack_api login creation
        ├── 02_schema/          # 7 normalized tables & indexes
        ├── 03_programmability/ # 4 transactional stored procedures & 2 views
        ├── 04_seed_data/       # Sample data
        └── 05_reset_and_maintenance/


Getting StartedPrerequisitesFlutter SDK (3.x+)Node.js (18.x+) and npmMicrosoft SQL Server Express (SQLEXPRESS) & SQL Server Management Studio (SSMS)1. Database Setup (FixTrackDB)Open SSMS and enable SQL Server and Windows Authentication mode (Mixed Mode) in Server Properties → Security.Enable TCP/IP on static port 1433 for SQLEXPRESS and restart the SQL Server (SQLEXPRESS) service via services.msc.Execute the SQL scripts inside backend/database/ in order:01_setup/ (Creates FixTrackDB and fixtrack_api login)02_schema/ (Creates all 7 tables and indexes)03_programmability/views/ (Creates vw_CustomerRepairDashboard and vw_ShopRepairDashboard)03_programmability/stored_procedures/ (Creates sp_CreateRepairRequest, sp_SendEstimate, sp_AcceptEstimate, sp_UpdateRepairStatus)2. Backend Setupcd backend/backend
npm install


Create a .env file in backend/backend/:PORT=5000
NODE_ENV=development
DB_SERVER=localhost
DB_INSTANCE=SQLEXPRESS
DB_PORT=1433
DB_DATABASE=FixTrackDB
DB_USER=fixtrack_api
DB_PASSWORD=FixTrack@2026!
DB_ENCRYPT=false
DB_TRUST_SERVER_CERTIFICATE=true
JWT_SECRET=fixtrack_super_secret_jwt_key_2026
JWT_EXPIRES_IN=7d


Start the API server:npm start


The backend will run at http://localhost:5000. Verify connectivity via GET http://localhost:5000/api/health/db.3. Frontend Setupcd frontend
flutter pub get
flutter run -d chrome


Note: If running on an Android Emulator, update the API base URL in frontend/lib/services/api_service.dart from http://localhost:5000/api to http://10.0.2.2:5000/api.Core API EndpointsModuleEndpointsAccessHealthGET /api/health, GET /api/health/dbPublicAuthPOST /api/auth/register, POST /api/auth/login, GET /api/auth/mePublic / AuthShopsGET /api/shops, GET /api/shops/:id, POST /api/shops, PUT /api/shops/:idPublic / BusinessRequestsPOST /api/requests, GET /api/requests/my-requests, GET /api/requests/shop/:shopId, PATCH /api/requests/:id/statusCustomer / BusinessEstimatesPOST /api/estimates, GET /api/estimates/request/:requestId, PATCH /api/estimates/:id/respondBusiness / CustomerBookingsGET /api/bookings/my-bookings, GET /api/bookings/shop/:shopId, GET /api/bookings/:id, PATCH /api/bookings/:id/statusCustomer / BusinessNotificationsGET /api/notifications, PATCH /api/notifications/read-all, PATCH /api/notifications/:id/readAuthenticatedDashboardGET /api/dashboard/customer, GET /api/dashboard/shop/:shopIdCustomer / BusinessTesting & Quality AssuranceThe integrated full-stack application passed 37 / 37 structured test cases:31 Validation & Security Checks: Verified form validators (empty fields, email/phone format, password length, duplicate emails, invalid costs), business rule guards (forward-only status progression, duplicate quote prevention), and JWT/RBAC protection (HTTP 401 / 403).6 Core End-to-End Workflows: Verified dual-role registration/login, repair submission, estimate dispatch, booking confirmation, 5-stage tracking, and SQL Server persistence across restarts.Team ContributionsAdarsha Chaulagai — Frontend Development: Designed and built the Flutter mobile app (Customer and Repair Shop sides) using a layered architecture (Screens → AppService → ApiService → Models), Material 3 UI, form validation, and JWT role-based navigation.Himal Adhikari — Backend Development: Designed and developed the 4-layer Node.js/Express REST API, JWT & RBAC security, parameterized MS SQL Server (FixTrackDB) integration with stored procedures and views, and Postman API verification.Swodesh Singh — QA Testing & Integration: Conducted full-stack integration debugging (SQL Server TCP/IP port 1433, Mixed Mode authentication, .env schema mapping), executed all 37 validation and end-to-end test cases, and authored QA documentation.
