# 🏠 StayLo Backend API

Secure, scalable **NestJS** backend foundation for the **StayLo** Room Rental & Property Management mobile application.

Powered by:
- **NestJS 10** (TypeScript, Modular Architecture)
- **PostgreSQL 16** (Containerized with Docker & Persistent Volume)
- **Prisma ORM 5** (Type-safe Database Client & Studio Visualizer)
- **Security Suite** (Helmet HTTP Headers, Strict CORS, Throttler Rate Limiting, Joi Environment Validation, Global Exception Masking)

---

## 📋 Table of Contents
1. [Prerequisites](#-prerequisites)
2. [Quickstart Guide](#-quickstart-guide)
3. [Docker & PostgreSQL Management](#-docker--postgresql-management)
4. [Prisma ORM & Prisma Studio](#-prisma-orm--prisma-studio)
5. [Environment Variables](#-environment-variables)
6. [Security & Architecture](#-security--architecture)
7. [Health Check Endpoint](#-health-check-endpoint)
8. [Project Structure](#-project-structure)

---

## 🛠 Prerequisites

Ensure you have the following installed on your machine:
- **Node.js**: v18.0.0 or higher (v20+ recommended)
- **npm**: v9.0.0 or higher
- **Docker Desktop**: Running with Linux container support

---

## ⚡ Quickstart Guide

From the `/backend` directory:

```bash
# 1. Install dependencies
npm install

# 2. Start PostgreSQL container in Docker
docker compose up -d

# 3. Generate the Prisma Client
npx prisma generate

# 4. Start the NestJS development server
npm run start:dev
```

Once started, verify the API is running:
- **Server Root**: [http://localhost:3000/api/v1](http://localhost:3000/api/v1)
- **Health Check**: [http://localhost:3000/api/v1/health](http://localhost:3000/api/v1/health)

---

## 🐳 Docker & PostgreSQL Management

The backend includes a production-grade `docker-compose.yml` that provisions PostgreSQL 16 with a persistent named volume (`staylo_pgdata`) so your database records persist across reboots and container restarts.

### Common Docker Commands

| Action | Command | Description |
| :--- | :--- | :--- |
| **Start Database** | `docker compose up -d` | Starts the PostgreSQL container in the background. |
| **Check Health** | `docker compose ps` | Displays container status and health (`healthy`). |
| **View Logs** | `docker compose logs -f postgres` | Follows real-time PostgreSQL container logs. |
| **Stop Database** | `docker compose stop` | Safely stops the container without losing data. |
| **Tear Down** | `docker compose down` | Stops and removes container and network (data preserved). |
| **Reset Everything** | `docker compose down -v` | ⚠️ **Wipes database and deletes the volume**. |

---

## 💎 Prisma ORM & Prisma Studio

Prisma is configured to connect to PostgreSQL at `postgresql://staylo_user:staylo_password@localhost:5432/staylo_db?schema=public`.

### 🔍 How to Open Prisma Studio

Prisma Studio is a visual database browser built into Prisma. You can use it to view, filter, sort, edit, and insert records directly in your PostgreSQL database from your web browser.

```bash
npx prisma studio
```

Once launched, open your browser at:
👉 **[http://localhost:5555](http://localhost:5555)**

### Useful Prisma Commands

```bash
# Regenerate Prisma Client types after editing schema.prisma
npx prisma generate

# Sync schema changes directly to the database (development)
npx prisma db push

# Create and apply migration files
npx prisma migrate dev --name init

# Open visual database browser
npx prisma studio
```

---

## 🗄 Database Models & Entity-Relationship Schema

The database schema matches the StayLo Flutter mobile screens (`lib/features/`):

| Model | Table Name | Key Purpose | Relations |
| :--- | :--- | :--- | :--- |
| **`User`** | `users` | Landlords & Renters with hashed credentials | Rooms, Leases, Invoices, Slips, Tickets |
| **`RefreshToken`** | `refresh_tokens` | Secure hashed JWT refresh tokens with rotation | `User` (Cascade delete) |
| **`PasswordResetCode`** | `password_reset_codes` | Hashed short-lived OTP reset codes with attempt counting | `User` (Cascade delete) |
| **`Room`** | `rooms` | Rental units (e.g. Room 204, North House) | `User` (Landlord), Leases, Tickets |
| **`Lease`** | `leases` | Active rental contracts, due dates & rent snapshots | Room, Landlord, Renter, Invoices |
| **`Invoice`** | `invoices` | Monthly bills with itemized utilities (Water, Electricity, Parking) & KHQR | Lease, Landlord, Renter, PaymentSlips |
| **`PaymentSlip`** | `payment_slips` | Renter receipt upload & Landlord review audit log | Invoice, Renter, Reviewer |
| **`MaintenanceTicket`** | `maintenance_tickets` | Repair tickets (e.g. `MT-026`, Leaking tap) | Room, Lease, Renter, Landlord |

### 🔒 Schema Security Rules
- **No Plaintext Secrets**: `password_hash`, `token_hash`, and `code_hash` only.
- **UUID Primary Keys**: Every table uses `@id @default(uuid()) @db.Uuid` to prevent enumeration and sequential scraping attacks.
- **Performance & Query Indexes**: All foreign keys, unique codes (`invoice_code`, `ticket_code`), and status fields are indexed.
- **Safe Cascade Policies**: Only tokens and reset codes cascade on user deletion; contracts and financial records use `Restrict` or `SetNull` to preserve financial audit history.

---

## 🔐 Environment Variables

Environment variables are defined in `.env` and strictly validated using **Joi** in `src/config/env.validation.ts`. The application will **fail fast** at startup if any required key is missing or invalid.

| Variable | Required | Default | Description |
| :--- | :---: | :--- | :--- |
| `NODE_ENV` | No | `development` | Environment mode (`development`, `production`, `test`) |
| `PORT` | No | `3000` | HTTP port the server listens on |
| `DATABASE_URL` | **Yes** | — | PostgreSQL connection string (`postgresql://...`) |
| `JWT_ACCESS_SECRET` | **Yes** | — | Secret key for signing access tokens (min. 16 chars) |
| `JWT_REFRESH_SECRET` | **Yes** | — | Secret key for signing refresh tokens (min. 16 chars) |
| `CORS_ORIGIN` | **Yes** | — | Allowed origin list (comma-separated, e.g. `http://localhost:3000`) |
| `THROTTLE_TTL` | No | `60000` | Rate limiter window in milliseconds (default: 60s) |
| `THROTTLE_LIMIT` | No | `100` | Maximum requests allowed per window (default: 100) |

> ⚠️ **Important**: `.env` contains confidential secrets and is strictly ignored by `.gitignore`. Never commit it to source control. Use `.env.example` as a template for other environments.

---

## 🛡 Security & Architecture

The foundation incorporates industry-standard security measures:

1. **Helmet HTTP Security Headers** (`src/main.ts`):
   - Mitigates Cross-Site Scripting (XSS), clickjacking, MIME sniffing, and removes sensitive headers like `X-Powered-By`.

2. **Strict CORS Policy** (`src/main.ts`):
   - Restricts API requests to authorized origins defined in `CORS_ORIGIN`. Unauthorized origins receive an HTTP error and are logged.

3. **Global Rate Limiting / Anti-DoS** (`@nestjs/throttler` in `src/app.module.ts`):
   - Applies an IP-based rate limiter (100 requests per 60 seconds) across all endpoints to mitigate brute-force and scraping attacks.

4. **Strict Payload Validation** (`src/main.ts`):
   - `ValidationPipe` with `whitelist: true` and `forbidNonWhitelisted: true` automatically rejects requests containing unexpected or malicious parameters.

5. **Safe Global Exception Filter** (`src/common/filters/all-exceptions.filter.ts`):
   - Prevents database error codes, SQL syntax, or internal stack traces from leaking to clients.
   - Standardizes all API error responses to `{ statusCode, message, timestamp, path }`.

---

## 🔐 Auth API Endpoints (`/api/v1/auth`)

All auth endpoints are strictly rate-limited and protected against enumeration, brute-force, and timing attacks.

| Method | Endpoint | Description | Rate Limit |
| :--- | :--- | :--- | :--- |
| `POST` | `/api/v1/auth/register` | Register new Landlord or Renter account with strong password | 10 req/min |
| `POST` | `/api/v1/auth/login` | Sign in with username/email & password (optional `room_number`) | 5 req/min |
| `POST` | `/api/v1/auth/refresh` | Rotate access & refresh token pair (with reuse theft detection) | 20 req/min |
| `POST` | `/api/v1/auth/logout` | Revoke active refresh token session in PostgreSQL | Global |
| `POST` | `/api/v1/auth/forgot-password` | Step 1: Generate & dispatch 6-digit OTP code (10 min expiry) | 5 req/min |
| `POST` | `/api/v1/auth/verify-reset-code` | Step 2: Verify 6-digit OTP code (max 5 failed attempts allowed) | 10 req/min |
| `POST` | `/api/v1/auth/reset-password` | Step 3: Set new password and revoke all active sessions | 5 req/min |
| `GET` | `/api/v1/auth/me` | Protected route: Return authenticated user profile | Global |

### Reusable Security Guards & Decorators
- **`JwtAuthGuard`**: Apply `@UseGuards(JwtAuthGuard)` to protect any controller or route.
- **`RolesGuard`**: Apply `@UseGuards(JwtAuthGuard, RolesGuard)` combined with `@Roles('LANDLORD')` or `@Roles('RENTER')` to enforce role-based access control.
- **`@CurrentUser()`**: Injects the authenticated user object into route handlers.

### Run Integration Tests
```bash
npm run test:auth
```

---

## 🩺 Health Check Endpoint

### `GET /api/v1/health`

Pings the server and runs an active query (`SELECT 1`) against PostgreSQL to verify connectivity.

#### Example Response (HTTP 200 OK)
```json
{
  "status": "ok",
  "info": {
    "database": {
      "status": "up",
      "latencyMs": 3
    }
  },
  "timestamp": "2026-11-20T17:15:00.000Z",
  "uptime": 45.2
}
```

#### Example Error Response when Database is Down (HTTP 503 Service Unavailable)
```json
{
  "statusCode": 503,
  "message": {
    "status": "error",
    "info": {
      "database": {
        "status": "down"
      }
    }
  },
  "timestamp": "2026-11-20T17:15:00.000Z",
  "path": "/api/v1/health"
}
```

---

## 📂 Project Structure

```
backend/
├── docker-compose.yml           # PostgreSQL 16 Docker service & volume
├── package.json                 # Project dependencies & npm scripts
├── tsconfig.json                # TypeScript compiler configuration
├── tsconfig.build.json          # Production build TS configuration
├── nest-cli.json                # Nest CLI configuration
├── .env                         # Local environment configuration (ignored by git)
├── .env.example                 # Public environment template
├── .gitignore                   # Git ignore rules for node_modules, dist, .env
├── prisma/
│   └── schema.prisma            # Prisma schema (PostgreSQL datasource)
└── src/
    ├── app.module.ts            # Root application module (Config, Throttler, Global guards)
    ├── main.ts                  # Application bootstrap (Helmet, CORS, Validation, Prefix)
    ├── common/
    │   └── filters/
    │       └── all-exceptions.filter.ts # Sanitized error masking filter
    ├── config/
    │   └── env.validation.ts    # Joi schema for fail-fast environment validation
    ├── health/
    │   ├── health.controller.ts # GET /api/v1/health implementation
    │   └── health.module.ts     # Health module
    └── prisma/
        ├── prisma.service.ts    # PrismaClient lifecycle & health probe
        └── prisma.module.ts     # Global database module
```
