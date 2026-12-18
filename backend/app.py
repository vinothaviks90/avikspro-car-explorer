"""
AviksPro Car Explorer — FastAPI backend.

Public read API (same JSON shape as the app's bundled files):
    GET  /api/catalogue/{country}          country = IN | CA (published only)
    GET  /api/models/{country}/{id}        single model
    GET  /api/search/{country}?q=swift

Admin API (header: X-API-Key; roles: admin > editor > viewer):
    POST   /admin/manufacturers            (editor+)
    POST   /admin/models                   (editor+)  create model + variants
    PUT    /admin/models/{db_id}           (editor+)  update fields
    DELETE /admin/models/{db_id}           (admin)
    POST   /admin/models/{db_id}/variants  (editor+)
    PUT    /admin/variants/{db_id}         (editor+)  price change -> price_history
    POST   /admin/models/{db_id}/publish   (admin)    approve & publish
    POST   /admin/models/{db_id}/unpublish (admin)
    POST   /admin/import/csv               (editor+)  bulk import (see template)
    GET    /admin/quality                  (viewer+)  data-quality review list

Data rules enforced here:
  * A variant price cannot be saved without source_name + source_url.
  * Price changes always append to price_history (nothing is overwritten).
  * Models are drafts until an admin publishes them.
  * Missing specs stay NULL -> the app renders "Not specified".

Run:  uvicorn app:app --host 0.0.0.0 --port 8000
Env:  DATABASE_URL=postgresql://user:pass@host:5432/carexplorer
      BOOTSTRAP_ADMIN_KEY=<long random>   (creates the first admin api_users row)
"""

import csv
import hashlib
import io
import os
from datetime import date
from typing import Any, Optional

import psycopg
from fastapi import Depends, FastAPI, File, Header, HTTPException, UploadFile
from pydantic import BaseModel

DATABASE_URL = os.environ.get(
    "DATABASE_URL", "postgresql://carexplorer:carexplorer@localhost:5432/carexplorer"
)

app = FastAPI(title="AviksPro Car Explorer API", version="1.0.0")


def db():
    return psycopg.connect(DATABASE_URL, row_factory=psycopg.rows.dict_row)


# ---------------------------------------------------------------- auth ----
ROLE_RANK = {"viewer": 1, "editor": 2, "admin": 3}


def require_role(min_role: str):
    def dep(x_api_key: str = Header(...)) -> dict:
        h = hashlib.sha256(x_api_key.encode()).hexdigest()
        with db() as conn:
            row = conn.execute(
                "SELECT name, role FROM api_users WHERE api_key_hash=%s AND active",
                (h,),
            ).fetchone()
        if not row or ROLE_RANK[row["role"]] < ROLE_RANK[min_role]:
            raise HTTPException(401, "Invalid API key or insufficient role")
        return row

    return dep


def audit(actor: str, action: str, entity: str, detail: dict | None = None):
    with db() as conn:
        conn.execute(
            "INSERT INTO audit_log(actor, action, entity, detail) VALUES (%s,%s,%s,%s)",
            (actor, action, entity, psycopg.types.json.Jsonb(detail or {})),
        )


# ------------------------------------------------------------- schemas ----
class VariantIn(BaseModel):
    name: str
    price: float
    priceType: str = "ex_showroom"
    transmission: Optional[str] = None
    fuel: Optional[str] = None
    engine: Optional[str] = None
    mileageKmL: Optional[float] = None
    fuelEconomyL100km: Optional[float] = None


class ModelIn(BaseModel):
    manufacturer: str
    model: str
    year: int
    status: str = "current"
    bodyType: Optional[str] = None
    seating: int = 5
    fuelTypes: list[str] = []
    transmissions: list[str] = []
    driveTrain: Optional[str] = None
    overview: str = ""
    keySpecs: dict[str, Any] = {}
    features: list[str] = []
    priceNote: Optional[str] = None
    sourceName: str
    sourceUrl: str
    priceVerifiedDate: Optional[date] = None
    freightPdi: Optional[float] = None
    imageUrl: Optional[str] = None
    variants: list[VariantIn] = []


# ------------------------------------------------------- serialization ----
def model_to_json(conn, m: dict) -> dict:
    variants = conn.execute(
        "SELECT * FROM variants WHERE model_id=%s ORDER BY price", (m["id"],)
    ).fetchall()
    man = conn.execute(
        "SELECT name FROM manufacturers WHERE id=%s", (m["manufacturer_id"],)
    ).fetchone()
    return {
        "manufacturer": man["name"],
        "model": m["model"],
        "year": m["year"],
        "status": m["status"],
        "bodyType": m["body_type"],
        "seating": m["seating"],
        "fuelTypes": m["fuel_types"] or [],
        "transmissions": m["transmissions"] or [],
        "driveTrain": m["drive_train"],
        "overview": m["overview"] or "",
        "keySpecs": m["key_specs"] or {},
        "features": m["features"] or [],
        "variants": [
            {
                "name": v["name"],
                "price": float(v["price"]),
                "priceType": v["price_type"],
                "transmission": v["transmission"],
                "fuel": v["fuel"],
                "engine": v["engine"],
                "mileageKmL": float(v["mileage_km_l"]) if v["mileage_km_l"] else None,
                "fuelEconomyL100km": float(v["fuel_economy_l100km"])
                if v["fuel_economy_l100km"]
                else None,
            }
            for v in variants
        ],
        "priceNote": m["price_note"],
        "sourceName": m["source_name"],
        "sourceUrl": m["source_url"],
        "priceVerifiedDate": str(m["price_verified_date"])
        if m["price_verified_date"]
        else None,
        "freightPdi": float(m["freight_pdi"]) if m["freight_pdi"] else None,
        "imageUrl": m["image_url"],
    }


# ------------------------------------------------------------ public API --
@app.get("/api/catalogue/{country}")
def catalogue(country: str):
    country = country.upper()
    if country not in ("IN", "CA"):
        raise HTTPException(404, "country must be IN or CA")
    with db() as conn:
        rows = conn.execute(
            "SELECT * FROM models WHERE country=%s AND published ORDER BY id",
            (country,),
        ).fetchall()
        return {
            "country": country,
            "currency": "INR" if country == "IN" else "CAD",
            "models": [model_to_json(conn, r) for r in rows],
        }


@app.get("/api/search/{country}")
def search(country: str, q: str):
    data = catalogue(country.upper())
    ql = q.lower()
    data["models"] = [
        m
        for m in data["models"]
        if ql in f"{m['manufacturer']} {m['model']} {m['bodyType']}".lower()
        or any(ql in v["name"].lower() for v in m["variants"])
    ]
    return data


@app.get("/health")
def health():
    with db() as conn:
        n = conn.execute("SELECT count(*) AS c FROM models").fetchone()["c"]
    return {"ok": True, "models": n}


# ------------------------------------------------------------- admin API --
@app.post("/admin/manufacturers")
def add_manufacturer(body: dict, user=Depends(require_role("editor"))):
    with db() as conn:
        row = conn.execute(
            "INSERT INTO manufacturers(name, country) VALUES (%s,%s) "
            "ON CONFLICT (name, country) DO UPDATE SET name=EXCLUDED.name "
            "RETURNING id",
            (body["name"], body["country"].upper()),
        ).fetchone()
    audit(user["name"], "create_manufacturer", body["name"])
    return {"id": row["id"]}


def _upsert_model(conn, body: ModelIn, country: str) -> int:
    if not body.sourceName or not body.sourceUrl:
        raise HTTPException(
            422, "sourceName and sourceUrl are required — no unsourced prices"
        )
    man = conn.execute(
        "INSERT INTO manufacturers(name, country) VALUES (%s,%s) "
        "ON CONFLICT (name, country) DO UPDATE SET name=EXCLUDED.name RETURNING id",
        (body.manufacturer, country),
    ).fetchone()
    row = conn.execute(
        """INSERT INTO models(manufacturer_id, country, model, year, status,
               body_type, seating, fuel_types, transmissions, drive_train,
               overview, key_specs, features, price_note, source_name,
               source_url, price_verified_date, freight_pdi, image_url)
           VALUES (%s,%s,%s,%s,%s,%s,%s,%s,%s,%s,%s,%s,%s,%s,%s,%s,%s,%s,%s)
           ON CONFLICT (manufacturer_id, model, year) DO UPDATE SET
               status=EXCLUDED.status, body_type=EXCLUDED.body_type,
               seating=EXCLUDED.seating, fuel_types=EXCLUDED.fuel_types,
               transmissions=EXCLUDED.transmissions,
               drive_train=EXCLUDED.drive_train, overview=EXCLUDED.overview,
               key_specs=EXCLUDED.key_specs, features=EXCLUDED.features,
               price_note=EXCLUDED.price_note, source_name=EXCLUDED.source_name,
               source_url=EXCLUDED.source_url,
               price_verified_date=EXCLUDED.price_verified_date,
               freight_pdi=EXCLUDED.freight_pdi, image_url=EXCLUDED.image_url,
               updated_at=now()
           RETURNING id""",
        (
            man["id"], country, body.model, body.year, body.status,
            body.bodyType, body.seating, body.fuelTypes, body.transmissions,
            body.driveTrain, body.overview,
            psycopg.types.json.Jsonb(body.keySpecs), body.features,
            body.priceNote, body.sourceName, body.sourceUrl,
            body.priceVerifiedDate, body.freightPdi, body.imageUrl,
        ),
    ).fetchone()
    mid = row["id"]
    for v in body.variants:
        vrow = conn.execute(
            """INSERT INTO variants(model_id, name, price, price_type,
                   transmission, fuel, engine, mileage_km_l, fuel_economy_l100km)
               VALUES (%s,%s,%s,%s,%s,%s,%s,%s,%s)
               ON CONFLICT (model_id, name) DO UPDATE SET
                   price=EXCLUDED.price, price_type=EXCLUDED.price_type,
                   transmission=EXCLUDED.transmission, fuel=EXCLUDED.fuel,
                   engine=EXCLUDED.engine, mileage_km_l=EXCLUDED.mileage_km_l,
                   fuel_economy_l100km=EXCLUDED.fuel_economy_l100km
               RETURNING id, (xmax = 0) AS inserted""",
            (mid, v.name, v.price, v.priceType, v.transmission, v.fuel,
             v.engine, v.mileageKmL, v.fuelEconomyL100km),
        ).fetchone()
        conn.execute(
            "INSERT INTO price_history(variant_id, price, source_name, "
            "source_url, verified_date, changed_by) VALUES (%s,%s,%s,%s,%s,%s)",
            (vrow["id"], v.price, body.sourceName, body.sourceUrl,
             body.priceVerifiedDate or date.today(), None),
        )
    return mid


@app.post("/admin/models/{country}")
def create_model(country: str, body: ModelIn, user=Depends(require_role("editor"))):
    country = country.upper()
    with db() as conn:
        mid = _upsert_model(conn, body, country)
    audit(user["name"], "upsert_model", f"{country}/{body.manufacturer} {body.model}")
    return {"id": mid, "published": False}


@app.post("/admin/models/{db_id}/publish")
def publish(db_id: int, user=Depends(require_role("admin"))):
    with db() as conn:
        conn.execute("UPDATE models SET published=TRUE WHERE id=%s", (db_id,))
    audit(user["name"], "publish", str(db_id))
    return {"id": db_id, "published": True}


@app.post("/admin/models/{db_id}/unpublish")
def unpublish(db_id: int, user=Depends(require_role("admin"))):
    with db() as conn:
        conn.execute("UPDATE models SET published=FALSE WHERE id=%s", (db_id,))
    audit(user["name"], "unpublish", str(db_id))
    return {"id": db_id, "published": False}


@app.delete("/admin/models/{db_id}")
def delete_model(db_id: int, user=Depends(require_role("admin"))):
    with db() as conn:
        conn.execute("DELETE FROM models WHERE id=%s", (db_id,))
    audit(user["name"], "delete_model", str(db_id))
    return {"deleted": db_id}


@app.put("/admin/variants/{db_id}")
def update_variant(db_id: int, body: dict, user=Depends(require_role("editor"))):
    if "price" in body and not (body.get("sourceName") and body.get("sourceUrl")):
        raise HTTPException(422, "A price change needs sourceName + sourceUrl")
    allowed = {"price", "transmission", "fuel", "engine",
               "mileageKmL", "fuelEconomyL100km", "name"}
    colmap = {"mileageKmL": "mileage_km_l",
              "fuelEconomyL100km": "fuel_economy_l100km"}
    sets = {colmap.get(k, k): v for k, v in body.items() if k in allowed}
    if not sets:
        raise HTTPException(422, "Nothing to update")
    with db() as conn:
        sql = "UPDATE variants SET " + ", ".join(f"{k}=%s" for k in sets) \
              + " WHERE id=%s RETURNING model_id, price"
        row = conn.execute(sql, (*sets.values(), db_id)).fetchone()
        if not row:
            raise HTTPException(404, "variant not found")
        if "price" in sets:
            conn.execute(
                "INSERT INTO price_history(variant_id, price, source_name, "
                "source_url, changed_by) VALUES (%s,%s,%s,%s,%s)",
                (db_id, sets["price"], body["sourceName"], body["sourceUrl"],
                 user["name"]),
            )
    audit(user["name"], "update_variant", str(db_id), sets)
    return {"id": db_id, "updated": list(sets)}


@app.get("/admin/quality")
def quality(user=Depends(require_role("viewer"))):
    """Data-quality review: unpublished drafts, stale prices, missing specs."""
    with db() as conn:
        unpublished = conn.execute(
            "SELECT count(*) c FROM models WHERE NOT published").fetchone()["c"]
        stale = conn.execute(
            "SELECT count(*) c FROM models WHERE published AND "
            "(price_verified_date IS NULL OR price_verified_date < CURRENT_DATE - 90)"
        ).fetchone()["c"]
        missing_specs = conn.execute(
            "SELECT count(*) c FROM models WHERE published AND "
            "(key_specs IS NULL OR key_specs = '{}'::jsonb)").fetchone()["c"]
        no_variants = conn.execute(
            "SELECT count(*) c FROM models m WHERE NOT EXISTS "
            "(SELECT 1 FROM variants v WHERE v.model_id = m.id)").fetchone()["c"]
    return {
        "unpublished_drafts": unpublished,
        "published_prices_older_than_90_days": stale,
        "published_missing_key_specs": missing_specs,
        "models_without_variants": no_variants,
    }


@app.post("/admin/import/csv")
async def import_csv(country: str, file: UploadFile = File(...),
                     user=Depends(require_role("editor"))):
    """
    CSV columns (see catalogue_template.csv):
    manufacturer,model,year,status,bodyType,seating,fuelTypes(| separated),
    transmissions(| separated),driveTrain,overview,priceNote,sourceName,
    sourceUrl,priceVerifiedDate,freightPdi,variantName,price,priceType,
    variantTransmission,variantFuel,variantEngine,mileageKmL,fuelEconomyL100km
    One row per variant; model fields repeat. Rows are upserted as DRAFTS —
    an admin publishes after review.
    """
    country = country.upper()
    text = (await file.read()).decode("utf-8-sig")
    rows = list(csv.DictReader(io.StringIO(text)))
    grouped: dict[str, ModelIn] = {}
    for r in rows:
        key = f"{r['manufacturer']}|{r['model']}|{r['year']}"
        if key not in grouped:
            grouped[key] = ModelIn(
                manufacturer=r["manufacturer"], model=r["model"],
                year=int(r["year"]), status=r.get("status") or "current",
                bodyType=r.get("bodyType") or None,
                seating=int(r.get("seating") or 5),
                fuelTypes=[x for x in (r.get("fuelTypes") or "").split("|") if x],
                transmissions=[x for x in (r.get("transmissions") or "").split("|") if x],
                driveTrain=r.get("driveTrain") or None,
                overview=r.get("overview") or "",
                priceNote=r.get("priceNote") or None,
                sourceName=r["sourceName"], sourceUrl=r["sourceUrl"],
                priceVerifiedDate=r.get("priceVerifiedDate") or None,
                freightPdi=float(r["freightPdi"]) if r.get("freightPdi") else None,
            )
        grouped[key].variants.append(VariantIn(
            name=r["variantName"], price=float(r["price"]),
            priceType=r.get("priceType") or "ex_showroom",
            transmission=r.get("variantTransmission") or None,
            fuel=r.get("variantFuel") or None,
            engine=r.get("variantEngine") or None,
            mileageKmL=float(r["mileageKmL"]) if r.get("mileageKmL") else None,
            fuelEconomyL100km=float(r["fuelEconomyL100km"])
            if r.get("fuelEconomyL100km") else None,
        ))
    ids = []
    with db() as conn:
        for body in grouped.values():
            ids.append(_upsert_model(conn, body, country))
    audit(user["name"], "csv_import", country, {"models": len(ids)})
    return {"imported_models": len(ids), "ids": ids, "published": False}


@app.on_event("startup")
def bootstrap():
    """Apply schema if needed and create the first admin from env."""
    with db() as conn:
        conn.execute(open(os.path.join(os.path.dirname(__file__), "schema.sql"))
                     .read())
        key = os.environ.get("BOOTSTRAP_ADMIN_KEY")
        if key:
            conn.execute(
                "INSERT INTO api_users(name, api_key_hash, role) VALUES (%s,%s,'admin') "
                "ON CONFLICT (api_key_hash) DO NOTHING",
                ("bootstrap-admin", hashlib.sha256(key.encode()).hexdigest()),
            )
