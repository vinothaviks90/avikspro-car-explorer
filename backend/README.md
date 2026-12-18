# AviksPro Car Explorer — Backend (FastAPI + PostgreSQL)

## What it does

- Public read API in exactly the JSON shape the Flutter app bundles:
  `GET /api/catalogue/IN`, `GET /api/catalogue/CA`, `GET /api/search/{cc}?q=`
- Secure admin API with **role-based API keys** (`viewer` < `editor` <
  `admin`, SHA-256 hashed at rest): full CRUD for manufacturers, models,
  variants and prices; discontinued marking; country availability;
  source URLs + verification timestamps on every price.
- **Approve-before-publish**: new/edited models stay drafts until an admin
  publishes them. The public API only serves published models.
- **Price history**: every price change appends a `price_history` row.
- **CSV bulk import** (template: `catalogue_template.csv`) — imports as
  drafts for review.
- **Data-quality endpoint**: drafts waiting, prices older than 90 days,
  missing spec blocks, models without variants.
- Source enforcement: a price cannot be created or changed without
  `sourceName` + `sourceUrl` (HTTP 422 otherwise).

## Local run

```bash
# 1) PostgreSQL (Docker example)
docker run -d --name carexplorer-db -p 5432:5432 \
  -e POSTGRES_USER=carexplorer -e POSTGRES_PASSWORD=CHANGE_ME \
  -e POSTGRES_DB=carexplorer postgres:16

# 2) API
cd backend
python -m venv .venv && source .venv/bin/activate
pip install -r requirements.txt
export DATABASE_URL=postgresql://carexplorer:CHANGE_ME@localhost:5432/carexplorer
export BOOTSTRAP_ADMIN_KEY=$(openssl rand -hex 24)   # keep this safe
python seed_loader.py                                # schema + verified seed (published)
uvicorn app:app --host 0.0.0.0 --port 8000
```

On startup the app applies `schema.sql` if needed and creates the first
admin key from `BOOTSTRAP_ADMIN_KEY`. Add more users by inserting into
`api_users` (store only the SHA-256 of each key).

Check: `curl localhost:8000/health` and
`curl localhost:8000/api/catalogue/IN | head`.

Admin example:

```bash
curl -X POST localhost:8000/admin/models/IN \
  -H "X-API-Key: $BOOTSTRAP_ADMIN_KEY" -H 'Content-Type: application/json' \
  -d @model.json        # ModelIn shape — see app.py docstring
curl -X POST localhost:8000/admin/models/3/publish \
  -H "X-API-Key: $BOOTSTRAP_ADMIN_KEY"
curl -X POST "localhost:8000/admin/import/csv?country=CA" \
  -H "X-API-Key: $BOOTSTRAP_ADMIN_KEY" -F file=@catalogue.csv
```

## Production notes

- Put the API behind HTTPS (Caddy/nginx/ALB) — API keys travel in headers.
- Run uvicorn under a process manager or container; the app is stateless,
  so it scales horizontally (AWS ECS/Fargate, App Runner, Fly.io, etc.).
- Back up PostgreSQL; `price_history` and `audit_log` are your paper trail.
- In the app: Profile → Backend URL → enter `https://your-host` → restart
  the app. Phones then read live published data and fall back to the
  bundled catalogue whenever the server is unreachable.
