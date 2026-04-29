# Deployment Guide — Eli's Learning Music School App (Vercel)

## Prerequisites
- GitHub account
- Vercel account (free tier)
- Supabase account
- OpenRouter API key (free tier available at openrouter.ai)

---

## Step 1: Supabase Setup

### 1.1 Create a Supabase Project
1. Go to [supabase.com](https://supabase.com) and create a new project
2. Note your **Project URL** and **anon/public key** from Settings → API
3. Choose a secure password for your admin account

### 1.2 Run the Database Schema
1. In Supabase Dashboard, go to **SQL Editor**
2. Copy and paste the contents of `music-school-schema.sql` (full schema)
3. Click **Run** to execute
4. Then run `music-school-schema-additions.sql` for the schedules + activities tables

This creates:
- `profiles` - User auth profiles
- `students` - Student records
- `books` - Book inventory
- `book_issuances` - Book checkout tracking
- `observations` - Teacher observation notes
- `reports` - Generated progress reports
- `attendance` - Attendance records
- `music_pieces` - Student piece progress
- `schedules` - Weekly lesson schedule slots
- `activities` - Activity log (auto-populated)

### 1.3 Enable Row Level Security
RLS is enabled by the schema. For initial testing, the policies allow all operations for authenticated users.

### 1.4 Create Your Admin Account
1. In Supabase Dashboard → **Authentication** → **Users**
2. Click **Add user** → **Create new user**
3. Enter your email and a secure password
4. Set `full_name` to your name

---

## Step 2: Deploy to Vercel

### 2.1 Create a GitHub Repository
1. Go to [github.com](https://github.com) and sign in
2. Click **+** → **New repository**
3. Fill in:
   - **Repository name:** `elis-learning` (or your choice)
   - **Description:** `Music school management app`
   - **Visibility:** Private (recommended)
   - **Do NOT** initialize with README
4. Click **Create repository**

### 2.2 Push to GitHub
Open terminal in your project folder:

```bash
git init
git add .
git commit -m "Initial commit - music school management app"
git remote add origin https://github.com/YOUR_USERNAME/elis-learning.git
git branch -M main
git push -u origin main
```

### 2.3 Connect Vercel to GitHub
1. Go to [vercel.com](https://vercel.com) and sign in with GitHub
2. Click **Add New** → **Project**
3. Find and select your `elis-learning` repository
4. **Framework Preset:** Vercel should auto-detect "Other"
5. **Root Directory:** `.` (leave as default)
6. **Build Command:** Leave empty
7. **Output Directory:** `.`
8. Click **Deploy**

Vercel will deploy automatically on every push to `main`.

---

## Step 3: Configure Environment Variables

### 3.1 In Vercel Dashboard
1. Go to your project → **Settings** → **Environment Variables**
2. Add each variable:

| Name | Value | Notes |
|------|-------|-------|
| `SUPABASE_URL` | `https://xxxx.supabase.co` | From Supabase → Settings → API |
| `SUPABASE_ANON_KEY` | `eyJ...` | From Supabase → Settings → API |
| `OPENROUTER_API_KEY` | `sk-or-v1...` | From [openrouter.ai](https://openrouter.ai) (free credits available) |

### 3.2 Redeploy
After adding environment variables, go to **Deployments** → click **...** on the latest → **Redeploy** to pick up the variables.

---

## Step 4: Update config.js

**Important:** Update `config.js` with your Supabase credentials before deploying. The Vercel function uses `process.env` directly, but the frontend config in `config.js` must match your Supabase project.

---

## Step 5: Verify the Deploy

### 5.1 Test Authentication
1. Visit your Vercel URL (e.g., `elis-learning.vercel.app`)
2. Try to log in with your Supabase credentials
3. If you see errors, check browser console

### 5.2 Test Supabase Connection
1. After login, go to **Students** tab
2. Try adding a student
3. Refresh the page — data should persist

### 5.3 Test Report Generation
1. Go to **Reports** tab
2. Select a student
3. Choose a tone
4. Click **Generate Report**
5. Should see AI-generated content

---

## Troubleshooting

### "Failed to fetch" errors
- Check if Supabase URL and anon key are correct in config.js
- Verify RLS policies allow your operations

### Serverless function errors
- Check Vercel Dashboard → Functions → function logs
- Verify OPENROUTER_API_KEY is set in environment variables
- Check OpenRouter API status and quota at openrouter.ai

### CORS errors
- Vercel functions handle CORS automatically
- Ensure you're calling `/api/generate-report`

---

## File Structure Reference

```
project-root/
├── index.html          # Main application (HTML/CSS/JS)
├── config.js           # Supabase credentials (gitignored)
├── vercel.json         # Vercel configuration
├── api/
│   └── generate-report.js  # Serverless function for OpenRouter
├── music-school-schema.sql  # Full database schema
├── music-school-schema-additions.sql  # New tables (schedules, activities)
└── DEPLOYMENT.md       # This file
```

---

## Security Notes
- **Never commit config.js** — it contains your Supabase credentials
- **OPENROUTER_API_KEY** must only exist in Vercel environment variables and the serverless function
- **Enable RLS** — all tables have Row Level Security enabled
- **Use HTTPS** — Vercel provides HTTPS automatically
