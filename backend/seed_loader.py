"""
Seed loader: imports the app's verified bundled catalogues
(../assets/data/india.json, ../assets/data/canada.json) into PostgreSQL
as PUBLISHED models with full price-history rows.

Usage:
    DATABASE_URL=postgresql://... python seed_loader.py [--draft]

Re-running is safe: models/variants upsert; a price-history row is added
only when the price actually changed since the last recorded value.
"""

import json
import os
import sys

import psycopg

HERE = os.path.dirname(os.path.abspath(__file__))
DATA = os.path.join(HERE, "..", "assets", "data")
DATABASE_URL = os.environ.get(
    "DATABASE_URL", "postgresql://carexplorer:carexplorer@localhost:5432/carexplorer"
)
PUBLISH = "--draft" not in sys.argv


def load(conn, path: str, country: str):
    data = json.load(open(path))
    n_models = n_variants = 0
    for m in data["models"]:
        man = conn.execute(
            "INSERT INTO manufacturers(name, country) VALUES (%s,%s) "
            "ON CONFLICT (name, country) DO UPDATE SET name=EXCLUDED.name "
            "RETURNING id",
            (m["manufacturer"], country),
        ).fetchone()
        row = conn.execute(
            """INSERT INTO models(manufacturer_id, country, model, year, status,
                   body_type, seating, fuel_types, transmissions, drive_train,
                   overview, key_specs, features, price_note, source_name,
                   source_url, price_verified_date, freight_pdi, image_url,
                   published)
               VALUES (%s,%s,%s,%s,%s,%s,%s,%s,%s,%s,%s,%s,%s,%s,%s,%s,%s,%s,%s,%s)
               ON CONFLICT (manufacturer_id, model, year) DO UPDATE SET
                   status=EXCLUDED.status, body_type=EXCLUDED.body_type,
                   seating=EXCLUDED.seating, fuel_types=EXCLUDED.fuel_types,
                   transmissions=EXCLUDED.transmissions,
                   drive_train=EXCLUDED.drive_train, overview=EXCLUDED.overview,
                   key_specs=EXCLUDED.key_specs, features=EXCLUDED.features,
                   price_note=EXCLUDED.price_note,
                   source_name=EXCLUDED.source_name,
                   source_url=EXCLUDED.source_url,
                   price_verified_date=EXCLUDED.price_verified_date,
                   freight_pdi=EXCLUDED.freight_pdi,
                   image_url=EXCLUDED.image_url, published=EXCLUDED.published,
                   updated_at=now()
               RETURNING id""",
            (
                man[0], country, m["model"], m["year"], m.get("status", "current"),
                m.get("bodyType"), m.get("seating", 5), m.get("fuelTypes", []),
                m.get("transmissions", []), m.get("driveTrain"),
                m.get("overview", ""),
                psycopg.types.json.Jsonb(m.get("keySpecs", {})),
                m.get("features", []), m.get("priceNote"), m.get("sourceName"),
                m.get("sourceUrl"), m.get("priceVerifiedDate"),
                m.get("freightPdi"), m.get("imageUrl"), PUBLISH,
            ),
        ).fetchone()
        mid = row[0]
        n_models += 1
        for v in m.get("variants", []):
            vrow = conn.execute(
                """INSERT INTO variants(model_id, name, price, price_type,
                       transmission, fuel, engine, mileage_km_l,
                       fuel_economy_l100km)
                   VALUES (%s,%s,%s,%s,%s,%s,%s,%s,%s)
                   ON CONFLICT (model_id, name) DO UPDATE SET
                       price=EXCLUDED.price, price_type=EXCLUDED.price_type,
                       transmission=EXCLUDED.transmission, fuel=EXCLUDED.fuel,
                       engine=EXCLUDED.engine,
                       mileage_km_l=EXCLUDED.mileage_km_l,
                       fuel_economy_l100km=EXCLUDED.fuel_economy_l100km
                   RETURNING id""",
                (mid, v["name"], v["price"], v.get("priceType", "ex_showroom"),
                 v.get("transmission"), v.get("fuel"), v.get("engine"),
                 v.get("mileageKmL"), v.get("fuelEconomyL100km")),
            ).fetchone()
            last = conn.execute(
                "SELECT price FROM price_history WHERE variant_id=%s "
                "ORDER BY recorded_at DESC LIMIT 1", (vrow[0],),
            ).fetchone()
            if not last or float(last[0]) != float(v["price"]):
                conn.execute(
                    "INSERT INTO price_history(variant_id, price, source_name, "
                    "source_url, verified_date, changed_by) "
                    "VALUES (%s,%s,%s,%s,%s,'seed_loader')",
                    (vrow[0], v["price"], m.get("sourceName"),
                     m.get("sourceUrl"), m.get("priceVerifiedDate")),
                )
            n_variants += 1
    return n_models, n_variants


def main():
    with psycopg.connect(DATABASE_URL) as conn:
        conn.execute(open(os.path.join(HERE, "schema.sql")).read())
        for country, fname in (("IN", "india.json"), ("CA", "canada.json")):
            nm, nv = load(conn, os.path.join(DATA, fname), country)
            print(f"{country}: {nm} models, {nv} variants "
                  f"({'published' if PUBLISH else 'draft'})")
        conn.commit()
    print("Seed complete.")


if __name__ == "__main__":
    main()
