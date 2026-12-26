# Sara777 — Complete AWS Deployment & Linking Guide (For DevOps)

Repository: **https://github.com/PrakharsharmA352/sara777**  
Domain: **https://sara777.work**

---

## 1. System Architecture & How Everything Connects

```text
+---------------------------+        HTTPS /api/v1/...        +-------------------------------+
|  Flutter Mobile App       | ------------------------------> |  Nginx / Apache (sara777.work)|
|  (Android APK - lib/)     |                                 |                               |
+---------------------------+                                 |  1) /       --> Admin Web     |
                                                              |     (/var/www/sara777/        |
+---------------------------+        Browser loads /          |      admin/build/web/)        |
|  Admin Web Browser        | ------------------------------> |                               |
|  https://sara777.work/    |        Calls /api/v1/...        |  2) /api/   --> PHP 8.1+ API  |
+---------------------------+                                 |     (/var/www/sara777/        |
                                                              |      api/public/index.php)    |
                                                              +---------------+---------------+
                                                                              |
                                                                              | PDO MySQL (Port 3306)
                                                                              v
                                                              +-------------------------------+
                                                              |  MySQL Database               |
                                                              |  Host: 65.0.140.221           |
                                                              |  DB:   myapp_db               |
                                                              +-------------------------------+
```

### Important Linking Summary
- **Admin Web Panel (`https://sara777.work/`)**:
  - Pre-built static web files are already committed inside **`admin/build/web/`** (so Flutter SDK is **not** required on the AWS server).
  - Configured in `admin/lib/services/admin_api.dart` to call **`https://sara777.work/api/v1`**.
- **PHP REST API (`https://sara777.work/api/v1/...`)**:
  - Source folder is **`api/`**. Public web entry point is **`api/public/index.php`**.
  - `api/src/Core/Request.php` automatically strips `/api` from the incoming request path so `/api/v1/health` routes cleanly to `/v1/health`.
- **Flutter User Mobile App (`lib/`)**:
  - Configured in `lib/services/api_service.dart` to call **`https://sara777.work/api/v1`**.
  - Built into an Android APK (`flutter build apk --release`) for phones — **not** hosted on the AWS web server.

---

## 2. Repository Folder Breakdown

| Path in Git Repo | Purpose | Hosted on AWS? |
|---|---|---|
| `api/` | Zero-dependency PHP 8.1+ REST API (JWT + MySQL PDO) | Yes (`/var/www/sara777/api`) |
| `api/public/index.php` | Front controller for all `/api/v1/*` endpoints | Yes (Web root for `/api/`) |
| `api/database/schema.sql` | Creates all 11 MySQL tables in `myapp_db` | Run once on MySQL |
| `api/database/seed.sql` | Inserts default Admin login, 18 markets, 18 game rates, settings | Run once on MySQL |
| `api/.env.example` | Environment config template (already filled with `myapp_db` details) | Copy to `api/.env` on server |
| `api/nginx.conf.example` | Ready-to-use Nginx config (`/` = Admin Web, `/api/` = PHP API) | Copy to `/etc/nginx/sites-available/` |
| `admin/build/web/` | **Latest compiled Admin Panel web build** | Yes (Web root for `/`) |
| `admin/` | Flutter Web Admin source code (for future rebuilds) | Only `admin/build/web/` is served |
| `lib/`, `android/`, `ios/`, `assets/` | Flutter User Mobile App source | No (built into APK for mobile) |

---

## 3. Exact Server Directory Structure on AWS

Place the cloned repo at `/var/www/sara777`:

```text
/var/www/sara777/
├── admin/
│   └── build/
│       └── web/                 <-- Served at https://sara777.work/
│           ├── index.html
│           ├── main.dart.js
│           ├── flutter_bootstrap.js
│           └── assets/
└── api/
    ├── .env                     <-- Copied from api/.env.example
    ├── .htaccess                <-- Used if Apache; Nginx ignores it
    ├── database/
    │   ├── schema.sql
    │   └── seed.sql
    ├── public/
    │   └── index.php            <-- Served at https://sara777.work/api/
    └── src/                     <-- Private PHP source (NOT publicly exposed)
        ├── Config/
        ├── Controllers/
        └── Core/
```

---

## 4. Step 1 — Import Tables into Existing Database (`myapp_db`)

Your MySQL database **`myapp_db`** already exists with:
- **Host:** `65.0.140.221`
- **Port:** `3306`
- **Database:** `myapp_db`
- **Username:** `myapp_user`
- **Password:** `MyApp@2026#Secure`

### Run on AWS server (or any machine with MySQL access to `65.0.140.221`):

```bash
cd /var/www/sara777/api/database

# 1. Import all 11 tables
mysql -h 65.0.140.221 -u myapp_user -p'MyApp@2026#Secure' myapp_db < schema.sql

# 2. Import initial Admin account, 18 markets, 18 game rates, and settings
mysql -h 65.0.140.221 -u myapp_user -p'MyApp@2026#Secure' myapp_db < seed.sql
```

> **Note if `CREATE DATABASE` permission error occurs on existing DB:**  
> Lines 5–7 of `api/database/schema.sql` contain `CREATE DATABASE IF NOT EXISTS myapp_db ...;`.  
> If `myapp_user` only has permissions inside `myapp_db` and MySQL throws `Access denied` on line 5, remove lines 5–7 (keeping `USE myapp_db;`) or run `sed -i '/CREATE DATABASE/,/COLLATE/d' schema.sql` before importing.

### Verify Tables & Seed Data:
```bash
mysql -h 65.0.140.221 -u myapp_user -p'MyApp@2026#Secure' myapp_db -e "SHOW TABLES; SELECT COUNT(*) AS total_markets FROM markets; SELECT id, email FROM admins;"
```
Expected: **11 tables**, **18 markets**, and **`admin@sara777.com`**.

---

## 5. Step 2 — Clone Project & Install Requirements on AWS EC2 (Ubuntu)

### A. Install Nginx, PHP 8.1+ (FPM + extensions), Git, and MySQL Client
```bash
sudo apt update
sudo apt install -y nginx git mysql-client php-fpm php-mysql php-mbstring php-json php-curl
```
Verify required PHP extensions:
```bash
php -m | grep -E "pdo_mysql|mbstring|json"
```

### B. Clone Repository into `/var/www/sara777`
```bash
sudo mkdir -p /var/www/sara777
sudo chown -R $USER:$USER /var/www/sara777
git clone https://github.com/PrakharsharmA352/sara777.git /var/www/sara777
```

### C. Create Server `.env` File
```bash
cd /var/www/sara777/api
cp .env.example .env
```
*(Database credentials are already pre-filled in `.env.example` and `api/src/Config/Database.php`. For security, generate a fresh `JWT_SECRET` in `api/.env`, e.g. `openssl rand -hex 32`.)*

Set proper permissions:
```bash
sudo chown -R www-data:www-data /var/www/sara777
sudo chmod 640 /var/www/sara777/api/.env
```

---

## 6. Step 3 — Remove Old Landing Page & Host Admin + API (Nginx)

To replace the existing page currently opening on `sara777.work` with the **Sara777 Admin Panel** and connect **`/api/`**:

### A. Check Installed PHP-FPM Socket Name
```bash
ls /run/php/
# Example output: php8.2-fpm.sock  OR  php8.3-fpm.sock  OR  php8.1-fpm.sock
```

### B. Copy & Enable Nginx Site Config
```bash
sudo cp /var/www/sara777/api/nginx.conf.example /etc/nginx/sites-available/sara777
```
If your PHP-FPM socket from step A is NOT `php8.2-fpm.sock` (for example `php8.3-fpm.sock`), update both `fastcgi_pass` lines in `/etc/nginx/sites-available/sara777`:
```bash
sudo nano /etc/nginx/sites-available/sara777
```

### C. Disable Old Site / Default Page & Activate `sara777`
```bash
# Disable the default/old site so the old page stops showing
sudo rm -f /etc/nginx/sites-enabled/default
# (If you had another custom site file in /etc/nginx/sites-enabled/, remove or disable it too)

# Enable Sara777 config
sudo ln -sf /etc/nginx/sites-available/sara777 /etc/nginx/sites-enabled/sara777

# Test & reload Nginx
sudo nginx -t
sudo systemctl reload nginx
```

### D. Enable HTTPS (SSL) for `https://sara777.work`
```bash
sudo apt install -y certbot python3-certbot-nginx
sudo certbot --nginx -d sara777.work -d www.sara777.work
```
*(Ensure DNS A-record for `sara777.work` and AWS EC2 Security Group ports **80 (HTTP)** and **443 (HTTPS)** are open inbound. If MySQL `65.0.140.221` is on RDS/another server, allow this EC2's IP on port **3306**.)*

---

## 7. Alternative: If Using Apache Instead of Nginx

If the server runs Apache instead of Nginx:
1. Enable `mod_rewrite` and `mod_headers`:
   ```bash
   sudo a2enmod rewrite headers
   ```
2. Configure VirtualHost for `sara777.work`:
   ```apache
   <VirtualHost *:80>
       ServerName sara777.work
       ServerAlias www.sara777.work

       DocumentRoot /var/www/sara777/admin/build/web

       <Directory /var/www/sara777/admin/build/web>
           Options -Indexes +FollowSymLinks
           AllowOverride All
           Require all granted
           FallbackResource /index.html
       </Directory>

       Alias /api /var/www/sara777/api/public
       <Directory /var/www/sara777/api/public>
           Options -Indexes +FollowSymLinks
           AllowOverride All
           Require all granted
       </Directory>
   </VirtualHost>
   ```
   *(The `api/.htaccess` file already forwards the `Authorization` header and routes `/api/v1/*` to `api/public/index.php`.)*

---

## 8. Step 4 — Enable 1-Minute Live Market & Result Sync Cron

The backend syncs all markets, timings, and live open/close results from `https://sattaapi.com/wp-json/satta/v1/results` via **`api/cron/sync_results.php`** (and settles pending winning/losing bids automatically).

1. **Test the sync script manually once on AWS:**
   ```bash
   /usr/bin/php /var/www/sara777/api/cron/sync_results.php --force
   ```
2. **Add the 1-minute cron job (`crontab -e`):**
   ```cron
   * * * * * /usr/bin/php /var/www/sara777/api/cron/sync_results.php >> /var/log/sara777_sync.log 2>&1
   ```
3. **Manage from Admin Panel:**
   - Login at `https://sara777.work/` -> open **Live API Sync** in the sidebar.
   - View last sync status, API expiry, toggle Auto-Sync ON/OFF, edit `api_key` / `domain_key`, trigger **Sync Live Results Now**, or enable/disable individual markets.

---

## 9. Step 5 — Verification Checklist After Deployment

1. **Test PHP API Health Endpoint:**
   ```bash
   curl -i https://sara777.work/api/v1/health
   ```
   Expected response (`200 OK`):
   ```json
   {"success":true,"message":"OK","data":{"service":"Sara777 API","time":"..."}}
   ```
2. **Test Database Connection via API:**
   ```bash
   curl -s https://sara777.work/api/v1/markets
   ```
   Expected: JSON list containing 18 markets (`KARNATAKA DAY`, `KALYAN`, etc.).
3. **Open Admin Panel in Browser:**
   - Visit **`https://sara777.work/`**
   - The old page should be gone and the **Sara777 Admin Login** page should load.
   - **Default Admin Credentials:**
     - **Email:** `admin@sara777.com`
     - **Password:** `password`
   - *(Change this password immediately after first login!)*
4. **Mobile App:**
   - The Flutter app (`lib/services/api_service.dart`) already points to `https://sara777.work/api/v1`.
   - Build release APK anytime with:
     ```bash
     flutter build apk --release
     ```

---

## 9. Future Updates Workflow
- **To update API code on server:**
  ```bash
  cd /var/www/sara777 && git pull origin main
  ```
- **To rebuild Admin Web locally (if Admin UI changes):**
  ```bash
  cd admin
  flutter build web --release
  # Commit & push admin/build/web/ to GitHub, then git pull on AWS
  ```
