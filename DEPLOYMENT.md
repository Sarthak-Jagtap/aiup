# Deployment Flow

This project is set up for:

- FastAPI backend on Render using Docker
- Flutter web frontend on Netlify
- Neon Postgres through `DATABASE_URL`
- Cloudinary storage through `CLOUDINARY_URL`

## 1. Neon Postgres

Create a free Neon project and copy the pooled or direct connection string.
Use the SQLAlchemy/Postgres URL as:

```text
DATABASE_URL=postgresql://USER:PASSWORD@HOST/DBNAME?sslmode=require
```

## 2. Cloudinary

Create a free Cloudinary account and copy the API environment variable:

```text
CLOUDINARY_URL=cloudinary://API_KEY:API_SECRET@CLOUD_NAME
```

Inspection media and generated reports are uploaded to Cloudinary when this
value is present. Without it, local development still uses `uploads/`.

## 3. Render Backend

Create a Render Web Service from the repo.

```text
Root Directory: code/backend
Runtime: Docker
Plan: Free
```

Set environment variables:

```text
DATABASE_URL=...
CLOUDINARY_URL=...
GEMINI_API_KEY=...
OPENWEATHER_API_KEY=...
```

The repository also includes `render.yaml`, so you can use Render Blueprint
deploy instead of entering the service settings manually.

After deploy, open:

```text
https://your-backend.onrender.com/
```

Expected response:

```json
{"message":"AIUP Backend is running"}
```

## 4. Netlify Frontend

Create a Netlify site from the repo. The repository includes `netlify.toml`,
so Netlify can use the correct Flutter build command and `build/web` publish
directory automatically.

Set Netlify environment variable:

```text
API_BASE_URL=https://aiup.onrender.com
```

The Netlify build installs Flutter first, then runs:

```text
flutter build web --release --dart-define=IS_PRODUCTION=true --dart-define=API_BASE_URL=$API_BASE_URL
```

If Netlify build time becomes too slow, build locally instead:

```bash
cd code/frontend
flutter build web --release --dart-define=IS_PRODUCTION=true --dart-define=API_BASE_URL=https://aiup.onrender.com
```

Then manually deploy `code/frontend/build/web`.
