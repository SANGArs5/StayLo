# StayLo

A full-stack room rental management platform for **Landlords** and **Renters**, built with **Flutter**, **NestJS**, and **PostgreSQL (Prisma + Docker)**.

## Project Structure

```text
stay_lo/
├── lib/                        # Flutter application (clean feature-based architecture)
│   ├── app/                    # App root widget & centralized named routes
│   ├── core/                   # Shared theme, constants, Dio API client, JWT storage, widgets
│   └── features/
│       ├── onboarding/         # Splash screen (session validation) & onboarding flow
│       ├── auth/               # Role selection, Sign In, Create Account, 3-step Forgot Password
│       └── home/               # Landlord & Renter dashboards, rooms, leases, invoices, maintenance
├── assets/
│   └── images/                 # StayLo brand assets
├── test/                       # Flutter widget tests
├── android/ web/ windows/ ios/ # Supported Flutter target platforms
└── backend/                    # NestJS REST API (/api/v1)
    ├── prisma/                 # PostgreSQL schema & migrations
    ├── src/                    # Auth, Rooms, Leases, Invoices, Payments, Maintenance, Dashboard, Uploads
    ├── storage/uploads/        # Authenticated uploaded images & payment slips
    ├── test/                   # Backend E2E test scripts
    ├── docker-compose.yml      # PostgreSQL 16 service definition
    └── .env.example            # Backend environment template
```

## Quick Start (3 Steps)

### 1. Start PostgreSQL with Docker
```bash
cd backend
cp .env.example .env
npm install
npm run docker:up
npx prisma migrate dev
```

### 2. Start the NestJS Backend API
```bash
# Inside backend/
npm run start:dev
```
The API runs at `http://localhost:3000/api/v1` (health check: `GET /api/v1/health`).

### 3. Run the Flutter App
```bash
# From the project root (stay_lo/)
flutter pub get
flutter run
```
- **Web / Windows / iOS**: automatically connects to `http://localhost:3000/api/v1`
- **Android Emulator**: automatically connects to `http://10.0.2.2:3000/api/v1`
- Override the API host anytime with `--dart-define=API_URL=https://your-api-domain/api/v1`.
