# Deploying Automatic Question Paper Generator System to Render + Cloudflare D1

This project is pre-configured to run on **Render (Docker / PHP 8.2 + Apache)** with **Cloudflare D1** as the serverless SQLite database.

## What Was Already Done
1. **Cloudflare D1 Schema & Seed Data Imported**:
   - Converted `aqpg/database/aqpg_db.sql` to SQLite/D1 format in `aqpg/database/aqpg_d1.sql`.
   - Imported all 8 tables (`users`, `registered_user_list`, `course_list`, `class_list`, `question_paper_list`, `question_list`, `choice_list`, `system_info`) and seed data into your D1 database (`automaticquestionpapergeneratorsystem`, ID: `5e697e2e-0d78-4582-b006-68524b809439`).
2. **D1 PHP Connector Added**:
   - `aqpg/classes/DBConnection.php` connects to Cloudflare D1 REST API and automatically translates legacy MySQL syntax (`INSERT ... SET`, `CONCAT(...)`, `RAND()`, `unix_timestamp(...)`) to D1 SQLite.
   - `aqpg/initialize.php` dynamically detects the Render `https://` URL and loads environment variables.
3. **Render Deployment Files Created**:
   - `Dockerfile` (PHP 8.2 + Apache + GD + mod_rewrite + dynamic `$PORT`)
   - `docker-entrypoint.sh`
   - `render.yaml` (Render Blueprint)
   - `aqpg/health.php` (Health check endpoint)

---

## Step-by-Step Deployment on Render

### Option A: Deploy via Render Blueprint (`render.yaml`) — Recommended
1. Push this project folder to a **GitHub** (or GitLab) repository.
   > `.env` is listed in `.gitignore`, so your `CF_API_TOKEN` will NOT be committed to Git.
2. Go to [Render Dashboard](https://dashboard.render.com/) -> **New +** -> **Blueprint**.
3. Connect your repository. Render will detect `render.yaml` automatically.
4. When prompted for `CF_API_TOKEN`, paste your Cloudflare API token:
   - `CF_API_TOKEN`: `<your Cloudflare API token>`
   *(Note: `DB_DRIVER`, `CF_ACCOUNT_ID`, `CF_D1_DATABASE_ID`, and `CF_D1_DATABASE_NAME` are already filled in `render.yaml`.)*
5. Click **Apply** and wait for the Docker build & deploy to finish.
6. Verify health at `https://<your-service>.onrender.com/health.php` -> should return `{"status":"ok","database":"cloudflare_d1","connected":true}`.

### Option B: Manual Web Service on Render
1. Go to **New +** -> **Web Service** and connect your repository.
2. Select **Language / Runtime**: `Docker`.
3. Set **Health Check Path**: `/health.php`.
4. Add **Environment Variables**:
   - `DB_DRIVER` = `d1`
   - `CF_ACCOUNT_ID` = `0dbcbea290a6e9dcba8f629175c05f58`
   - `CF_D1_DATABASE_ID` = `5e697e2e-0d78-4582-b006-68524b809439`
   - `CF_D1_DATABASE_NAME` = `automaticquestionpapergeneratorsystem`
   - `CF_API_TOKEN` = `<your Cloudflare API token>`
5. Click **Create Web Service**.

---

## Default Login Credentials (Seeded in D1)
- **Admin Panel** (`/admin/`):
  - Username: `admin` / Password: `admin123` *(MD5 hash in seeded DB — verify/change after login)*
- **Faculty / User Panel** (`/users/`):
  - Email: `cblake@sample.com`

> **Note on Render Free Tier Ephemeral Disk**: Uploaded images (avatars/logos) saved to `uploads/` on Render's free tier do not persist across container restarts/redeploys unless a Render Persistent Disk is attached. Database records (courses, classes, question papers, questions, choices, users) are stored permanently in Cloudflare D1.
