# Sara777 Backend API (PHP 8.1+ / MySQL 8 / AWS Ready)

Zero-dependency, production-ready PHP REST API serving both the **Sara777 Flutter App** and the **Admin Web Panel** with HMAC-SHA256 JWT authentication and atomic MySQL transactions.

## Folder Structure
```text
api/
├── .env.example          # Copy to .env and fill DB_PASS & JWT_SECRET
├── .htaccess             # Apache rewrite + Authorization header pass-through
├── nginx.conf.example    # Nginx config for AWS EC2
├── database/
│   ├── schema.sql        # 10 normalized InnoDB tables (Starline and Galidesawar games are `markets.category`; their rules are in `Core/SideGames.php`)
│   └── seed.sql          # Default admin, 18 markets, 18 game rates, settings
├── public/
│   └── index.php         # Front controller & route registry
└── src/
    ├── Config/           # Env loader & PDO transaction wrapper
    ├── Core/             # Jwt, Router, Request, Response, LedgerService, Settlement
    └── Controllers/      # Auth, Market, Bid, Wallet, Admin
```

## AWS EC2 + RDS Deployment Steps
1. **Upload `api/`** to `/var/www/sara777/api` on EC2 (PHP 8.1+ with `pdo_mysql`, `json`, `mbstring`).
2. **Create `.env`:**
   ```bash
   cp .env.example .env
   # Set DB_HOST (AWS RDS endpoint), DB_USER, DB_PASS, and a 64-char JWT_SECRET
   ```
3. **Import Database:**
   ```bash
   mysql -h <RDS_ENDPOINT> -u <DB_USER> -p < database/schema.sql
   mysql -h <RDS_ENDPOINT> -u <DB_USER> -p < database/seed.sql
   ```
4. **Point Apache/Nginx DocumentRoot** to `/var/www/sara777/api/public` (see `nginx.conf.example` or `.htaccess`).
5. **Default Admin Login** (`POST /api/v1/admin/login`):
   - Email: `admin@sara777.com`
   - Initial password: `password` *(update `admins.password_hash` immediately via `password_hash()` before going live)*.

## API Endpoints Summary
| Group | Method & Path | Auth |
|---|---|---|
| Health | `GET /api/v1/health` | Public |
| Auth | `POST /api/v1/auth/register`, `POST /api/v1/auth/login`, `POST /api/v1/admin/login` | Public |
| App Data | `GET /api/v1/markets`, `GET /api/v1/markets/{id}/chart`, `GET /api/v1/rates`, `GET /api/v1/settings`, `GET /api/v1/sliders/{id}/image`, `GET /api/v1/notifications` | Public |
| Profile | `GET /api/v1/auth/me`, `PUT /api/v1/auth/profile`, `POST /api/v1/auth/change-password`, `PUT /api/v1/auth/preferences` | JWT (`user`) |
| Bids | `POST /api/v1/bids`, `GET /api/v1/bids/history` | JWT (`user`) |
| Wallet | `GET /api/v1/wallet/passbook`, `GET/PUT /api/v1/wallet/bank-details`, `POST /api/v1/wallet/deposit-request`, `POST /api/v1/wallet/withdraw-request`, `GET /api/v1/wallet/requests` | JWT (`user`) |
| Admin | `GET /api/v1/admin/dashboard`, `GET /api/v1/admin/users`, `PATCH /api/v1/admin/users/{id}/toggle`, `POST /api/v1/admin/users/{id}/adjust-balance`, `GET/POST /api/v1/admin/markets`, `GET/PUT /api/v1/admin/rates`, `PUT/DELETE /api/v1/admin/bids/{id}`, `GET /api/v1/admin/results`, `POST /api/v1/admin/results/declare`, `POST /api/v1/admin/results/revert`, `GET /api/v1/admin/wallet-requests`, `POST /api/v1/admin/wallet-requests/{id}/process`, `GET /api/v1/admin/reports/bids`, `GET/PUT /api/v1/admin/settings`, `GET/POST /api/v1/admin/sliders`, `PATCH /api/v1/admin/sliders/{id}/toggle`, `DELETE /api/v1/admin/sliders/{id}`, `POST /api/v1/admin/notifications` | JWT (`admin`) |
