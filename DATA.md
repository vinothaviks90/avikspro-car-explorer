# Catalogue data — sources, coverage, update pipeline

## Rules

1. Prices/specs come only from sources actually read (official manufacturer
   pages/releases first, then reputable automotive publications/trackers).
2. Every model stores `sourceName`, `sourceUrl` (the exact page read) and
   `priceVerifiedDate`. The app shows all three on the car's page.
3. Anything not verified is `null` → the app shows **"Not specified"**.
4. Prices are never overwritten in the backend — every change appends a
   `price_history` row.
5. New/changed data enters as a **draft**; an admin publishes it
   (approve-before-publish). The public API and the app only see published
   models.

## Seed coverage (verified 2026-11-08)

**India — 20 models, 78 variants** (CarDekho model/variant/spec pages;
CarToq cross-checks on two base prices):
Maruti Suzuki Swift, Baleno, Brezza, Grand Vitara • Hyundai Creta, Venue,
i20 • Tata Nexon, Punch, Harrier, Nexon EV • Mahindra Scorpio-N, Thar,
XUV700 *(discontinued — flagged, succeeded by XUV 7XO)* • Kia Seltos, Sonet •
Toyota Innova Hycross, Fortuner • Honda Elevate • MG Hector.

**Canada — 22 models, 81 trims** (manufacturer media/newsroom releases for
Toyota, Mazda, Nissan, Kia, Honda + Unhaggle, AutoTrader.ca, Auto123,
The Car Guide and dealer-published manufacturer pricing where showroom
pages don't expose prices):
Toyota Corolla, RAV4, Camry • Honda Civic, CR-V, Accord • Hyundai Elantra,
Kona, Tucson, IONIQ 5 • Kia K4, Sportage, EV6 • Mazda Mazda3, CX-5 •
Ford F-150, Maverick • Subaru Crosstrek • Tesla Model 3, Model Y •
Volkswagen Tiguan • Nissan Rogue.

Known gaps (left null deliberately): Canadian safety ratings (no
Canadian-source rating verified), freight/PDI on 10 Canadian models (sources
bundle fees inconsistently — the app substitutes a labelled estimate),
Indian ARAI mileage for Scorpio-N / Thar / Harrier / Fortuner / Punch /
CNG variants, boot space and ground clearance on several models.

## Updating the data

**Option A — backend (recommended once deployed):**
1. Edit via the admin API (`POST /admin/models/{country}`) or bulk-load a
   CSV (`POST /admin/import/csv`, template: `backend/catalogue_template.csv`).
2. Review `GET /admin/quality` (drafts, prices older than 90 days, missing
   specs, models without variants).
3. Publish: `POST /admin/models/{id}/publish` (admin key).
4. Phones pick up live data on next launch when the backend URL is set.

**Option B — bundled data (offline builds):**
1. Edit `assets/data/india.json` / `canada.json` (same schema), updating
   `priceVerifiedDate` and sources.
2. Or regenerate from the database: `GET /api/catalogue/IN` returns exactly
   the bundled file's shape.
3. Rebuild the APK (version bump in `pubspec.yaml`).

**Option C — re-seed the database from the bundled files:**
`python backend/seed_loader.py` (idempotent; price history appended only
when a price actually changed).

## Photos (added in v1.0.1, 2026-11-08)

Every model carries one bundled photo (`assets/images/cars/`), sourced from
Wikimedia Commons under free licences only (public domain / CC0 / CC BY /
CC BY-SA). Per-photo photographer, licence and source page are stored in the
catalogue JSON (`imageCredit`, `imageLicense`, `imagePage`), shown on the
detail page, and listed in `IMAGE-CREDITS.md`. Photos are representative of
the model and may show a different model year, trim or market than the entry;
prices and specs still come only from the verified sources above. Manufacturer
press photos are copyrighted and are never bundled. To replace a photo: swap
the file in `assets/images/cars/` (keep the same filename) and update the
credit fields, or supply a backend `imageUrl`.

## Colours (added in v1.0.2, 2026-11-08)

Each model carries `colors` (official exterior colour names), plus
`colorsSourceName` / `colorsSourceUrl`. Verified for 33 of 42 models from the
manufacturer's own brochure / product card / order guide / official model
pages (India lists via CarDekho model pages, cross-checked against
manufacturer names). Raw research with per-model source URLs is kept in
`color-research/`. Models whose full palette could not be verified from an
official page keep an empty list and show "Not specified" in the app:
Mahindra XUV700 (discontinued), Honda Civic / CR-V / Accord, Kia EV6,
Mazda CX-5, Tesla Model 3 / Model Y, Nissan Rogue. Swatch dots in the app
are indicative tints derived from the colour name — not manufacturer paint
codes.

## Premium brands (added v1.1.0, 2026-11-08)

Canada +11 models (Acura Integra/RDX, Audi A4/Q5, BMW 3 Series/X3,
Mercedes-Benz C-Class/GLC, Lexus ES/RX, Volvo XC60 2027) and India +9
(BMW 3 Series LWB/X1, Mercedes-Benz A-Class Limousine [discontinued —
delisted Apr 2026, last recorded prices], Mercedes-Benz GLC, Audi A4/Q3,
Lexus ES/NX, Volvo XC60), all with sources and verified dates in each
entry. Canada catalogue: 33 models / 132 variants; India: 29 / 103.
Not added: Porsche Macan and Jeep Wrangler (Canada) — Porsche and Jeep
publish only freight-and-fees-inclusive prices in Canada, which would
double-count in the app's MSRP + freight/PDI + tax breakup; no bare-MSRP
list from the manufacturer could be verified.

## v1.2.0 additions (2026-11-08)

Why: the Canada catalogue had no vehicle seating more than 5, so an
8-seat recommendation returned nothing. This release fills the gaps.

Canada — family / max-seat additions (all 2026 unless noted):
Toyota Sienna (8), Honda Odyssey (8), Kia Carnival (8),
Toyota Grand Highlander (8), Honda Pilot (8), Kia Telluride (2025, 8 —
Kia skipped the 2026 model year in Canada), Hyundai Palisade (8),
Chevrolet Tahoe (9 — LS front bench), Chevrolet Suburban (9),
Cadillac Escalade (8, incl. ESV variants), Infiniti QX80 (8),
Infiniti QX60 (7), Toyota Highlander (8), Hyundai Santa Fe (7),
Kia Sorento (6 in Canada — captain's chairs only, verified),
Kia EV9 (7), Mazda CX-90 (8), Ford Explorer (7), Ford Expedition (8),
Chevrolet Silverado 1500 (6), Chevrolet Traverse (8),
Nissan Pathfinder (8), Subaru Ascent (2025, 8), Volkswagen Atlas (7),
GMC Yukon (8 — verified: the 9-seat bench is Tahoe/Suburban only),
GMC Sierra 1500 (6), GMC Acadia (8), Jeep Wrangler (5),
Porsche Macan (5, gasoline).
Sports/body-type additions: Ford Mustang (2025), Chevrolet Corvette (2025).

India — additions: Toyota Innova Crysta (8), Maruti Suzuki Invicto (8),
Mahindra Bolero Neo Plus (9), Skoda Slavia, Skoda Kushaq,
Volkswagen Virtus, Volkswagen Taigun, Renault Triber (7),
Nissan Magnite, Maruti Suzuki Ertiga (7), Maruti Suzuki Fronx,
Tata Safari (7), Mahindra XUV 3XO, Kia Carens (7), Honda City.
Correction: Toyota Innova Hycross seating fixed 7 -> 8 (8-seat variants
exist). Kia Carens safety rating shows the latest Global NCAP result
(0 Star, 2024 retest).

Jeep Wrangler and Porsche Macan are now included because true Canadian
base MSRPs were verified via The Car Guide's tables (the v1.1.0 note
above explains why manufacturer-published figures were not usable).

Photos: one exterior photo per model where a free-licence photo exists
(106 of 108 models) and an interior photo where one exists (91 of 108);
see IMAGE-CREDITS.md for the exceptions. Photos are representative —
year/trim/market may differ.

Catalogue after v1.2.0: Canada 64 models / 336 variants;
India 44 models / 258 variants. Total 108 models / 594 variants.

## v1.2.1 additions (2026-11-09)

Why: Mitsubishi was missing entirely (owner spotted it). A full brand
audit found more gaps; all are now filled with verified prices.

Canada (+42 models): Mitsubishi Outlander (7), Outlander PHEV (7),
Eclipse Cross, RVR; Buick Envista, Encore GX, Envision, Enclave (7);
Chrysler Pacifica (7); Dodge Durango (7), Hornet (discontinued, 2025
last prices); Ram 1500; Genesis G70, G80, GV60, GV70, GV80 (7);
Lincoln Corsair, Nautilus, Aviator (7), Navigator (8);
Land Rover Defender (8 in 130 form), Discovery (7), Range Rover,
Range Rover Sport, Velar, Evoque; Mini Cooper, Countryman;
Alfa Romeo Tonale, Giulia, Stelvio; Polestar 3, Polestar 4;
VinFast VF 8, VF 9 (7); Rivian R1T, R1S (7); Lucid Air, Gravity (7);
Maserati Grecale; Fiat 500e.
Not added: Jaguar (no new cars on sale in Canada), Polestar 2 (no 2026
Canada model — returns as a 2027). Genesis prices are all-in "One
Price" figures (freight included, noted per model). Buick Envista and
Encore GX prices are Buick Canada "starting at" figures that include
freight/fees — freightPdi left null so nothing double-counts.

India (+12 models): Citroen C3, eC3, Basalt, C5 Aircross; Jeep Compass,
Meridian (7), Wrangler, Grand Cherokee; BYD Atto 3, Seal, eMAX 7 (7),
Sealion 7. Mitsubishi sells no new cars in India (exited ~2020-21), so
there is no Mitsubishi India entry.

Photos: exteriors now on 160 of 162 models (only Invicto and Bolero Neo
Plus have none anywhere), interiors on 141 of 162. New photos all
visually verified on contact sheets.

Catalogue after v1.2.1: Canada 106 models / 499 variants;
India 56 models / 341 variants. Total 162 models / 840 variants.

## v1.3.0 brand sweep (verified 2026-11-14)

Full brand-by-brand audit of both catalogues; every missing brand/model on
sale new was researched from opened sources and added with `addedDate
2026-11-14` (they surface in the app's new "Recently added" Home section).

**Canada — 194 models, 960 variants** (+88 models): Mazda completed
(CX-70, CX-30, MX-5; CX-50 added as discontinued 2025 — shipments to Canada
paused May 2025), plus missing Toyota/Honda/Ford/Chevrolet/GMC/Hyundai/Kia/
Nissan/Infiniti/Subaru/Volkswagen/Jeep nameplates and the premium lines
(Acura MDX/ADX, Audi A3/A5/Q3/Q7/Q8, BMW 5 Series/X1/X5/X7/iX, Cadillac
CT5/XT5/Lyriq/Optiq, Lexus IS/NX/TX/UX/RZ/GX, Mercedes CLA/GLA/GLB/GLE/
E-Class, Porsche Cayenne/Taycan/911, Tesla Cybertruck, Volvo XC40/XC90/
EX30). Excluded with evidence: Acura TLX and Tesla Model S/X
(discontinued), Volvo EX90 (not imported to Canada for 2026), Kia K5
(discontinued 2024, no verifiable pricing). Photos: exteriors 194/194,
interiors 162/194 (free-licence Commons photos only; wrong picks found in
contact-sheet review were replaced: India Discovery/Bolero/GLE, Canada
CLA/BMW 5 Series).

**India — 119 models, 895 variants** (+63 models): new brands Land Rover
(7), Porsche (4) and Mini (2); premium additions (BMW 5 Series/X5/iX,
Mercedes C/E-Class/GLA/GLE, Audi A6/Q5/Q7, Lexus RX, Volvo XC90); and the
missing mainstream nameplates (Maruti Dzire/Jimny/Alto K10/Wagon R/XL6/
Victoris, Hyundai Exter, Alcazar, Verna, Grand i10 Nios, Ioniq 5, Tata
Altroz/Curvv/Tiago, Mahindra BE 6/XEV 9e/Bolero, Kia Syros/EV6/Carnival,
Toyota Hyryder/Glanza/Camry/Hilux, Honda Amaze, Skoda Kylaq/Kodiaq, VW
Tiguan/Golf GTI, MG Windsor/Astor/ZS EV/Comet/Gloster, Renault Kwid/Kiger,
Citroen Aircross). Hyundai Tucson, VW Tiguan and MG Gloster are flagged
discontinued with last-recorded prices. Photos: exteriors 112/119 (no
free-licence exact-model photo exists for Victoris, Verna, Windsor EV,
Gloster or Aircross), interiors 70/119. Lexus RX and Volvo XC90 prices
came from CarDekho's indexed content after its pages rate-limited the
direct read — flagged in those entries' overviews.
