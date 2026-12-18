// Data layer for AviksPro Car Explorer.
// Catalogue entries come ONLY from verified sources (see assets/data/*.json
// and each model's sourceName/sourceUrl/priceVerifiedDate). Fields that could
// not be verified are null and shown in the UI as "Not specified" — never
// guessed or filled in.

import 'dart:convert';
import 'package:flutter/services.dart' show rootBundle;

class Variant {
  final String name;
  final double price; // ex-showroom (IN) or base MSRP (CA), in file currency units
  final String priceType; // 'ex_showroom' | 'msrp'
  final String? transmission;
  final String? fuel;
  final String? engine;
  final double? mileageKmL; // India
  final double? fuelEconomyL100km; // Canada

  const Variant({
    required this.name,
    required this.price,
    required this.priceType,
    this.transmission,
    this.fuel,
    this.engine,
    this.mileageKmL,
    this.fuelEconomyL100km,
  });

  factory Variant.fromJson(Map<String, dynamic> j) => Variant(
        name: j['name'] as String,
        price: (j['price'] as num).toDouble(),
        priceType: (j['priceType'] as String?) ?? 'ex_showroom',
        transmission: j['transmission'] as String?,
        fuel: j['fuel'] as String?,
        engine: j['engine'] as String?,
        mileageKmL: (j['mileageKmL'] as num?)?.toDouble(),
        fuelEconomyL100km: (j['fuelEconomyL100km'] as num?)?.toDouble(),
      );

  bool get isElectric => (fuel ?? '').toLowerCase().contains('electric');
}

class CarModel {
  final String country; // 'IN' | 'CA'
  final String manufacturer;
  final String model;
  final int year;
  final String status; // 'current' | 'discontinued' | 'upcoming'
  final String bodyType;
  final int seating;
  final List<String> fuelTypes;
  final List<String> transmissions;
  final String? driveTrain;
  final String overview;
  final Map<String, dynamic> keySpecs; // raw, keys vary by country
  final List<String> features;
  final List<Variant> variants;
  final String? priceNote;
  final String sourceName;
  final String sourceUrl;
  final String priceVerifiedDate;
  final double? freightPdi; // Canada, model level when consistent
  final String? imageUrl; // admin-supplied via backend; null in seed data
  final String? imageAsset; // bundled photo, path under assets/images/
  final String? imageCredit; // photographer attribution for the bundled photo
  final String? imageLicense; // free licence of the bundled photo
  final String? imageInteriorAsset; // bundled interior photo, under assets/images/
  final String? imageInteriorCredit;
  final String? imageInteriorLicense;
  final List<String> colors; // official exterior colour names; [] = not verified
  final String colorsSourceName;
  final String colorsSourceUrl;
  final String? addedDate; // catalogue date this model was added (yyyy-mm-dd)

  const CarModel({
    required this.country,
    required this.manufacturer,
    required this.model,
    required this.year,
    required this.status,
    required this.bodyType,
    required this.seating,
    required this.fuelTypes,
    required this.transmissions,
    required this.driveTrain,
    required this.overview,
    required this.keySpecs,
    required this.features,
    required this.variants,
    required this.priceNote,
    required this.sourceName,
    required this.sourceUrl,
    required this.priceVerifiedDate,
    required this.freightPdi,
    required this.imageUrl,
    required this.imageAsset,
    required this.imageCredit,
    required this.imageLicense,
    required this.imageInteriorAsset,
    required this.imageInteriorCredit,
    required this.imageInteriorLicense,
    required this.colors,
    required this.colorsSourceName,
    required this.colorsSourceUrl,
    this.addedDate,
  });

  factory CarModel.fromJson(Map<String, dynamic> j, String country) => CarModel(
        country: country,
        manufacturer: j['manufacturer'] as String,
        model: j['model'] as String,
        year: (j['year'] as num).toInt(),
        status: (j['status'] as String?) ?? 'current',
        bodyType: (j['bodyType'] as String?) ?? 'Not specified',
        seating: (j['seating'] as num?)?.toInt() ?? 5,
        fuelTypes: ((j['fuelTypes'] as List?) ?? []).map((e) => '$e').toList(),
        transmissions:
            ((j['transmissions'] as List?) ?? []).map((e) => '$e').toList(),
        driveTrain: j['driveTrain'] as String?,
        overview: (j['overview'] as String?) ?? '',
        keySpecs: (j['keySpecs'] as Map?)?.cast<String, dynamic>() ?? {},
        features: ((j['features'] as List?) ?? []).map((e) => '$e').toList(),
        variants: ((j['variants'] as List?) ?? [])
            .map((e) => Variant.fromJson((e as Map).cast<String, dynamic>()))
            .toList(),
        priceNote: j['priceNote'] as String?,
        sourceName: (j['sourceName'] as String?) ?? 'Not specified',
        sourceUrl: (j['sourceUrl'] as String?) ?? '',
        priceVerifiedDate: (j['priceVerifiedDate'] as String?) ?? '',
        freightPdi: (j['freightPdi'] as num?)?.toDouble(),
        imageUrl: j['imageUrl'] as String?,
        imageAsset: j['image'] as String?,
        imageCredit: j['imageCredit'] as String?,
        imageLicense: j['imageLicense'] as String?,
        imageInteriorAsset: j['imageInterior'] as String?,
        imageInteriorCredit: j['imageInteriorCredit'] as String?,
        imageInteriorLicense: j['imageInteriorLicense'] as String?,
        colors: ((j['colors'] as List?) ?? []).map((e) => '$e').toList(),
        colorsSourceName: (j['colorsSourceName'] as String?) ?? '',
        colorsSourceUrl: (j['colorsSourceUrl'] as String?) ?? '',
        addedDate: j['addedDate'] as String?,
      );

  String get id => '${country}_${manufacturer}_${model}_$year'
      .replaceAll(' ', '-')
      .toLowerCase();
  String get fullName => '$manufacturer $model';
  bool get isNewlyAdded => addedDate != null;
  bool get isDiscontinued => status == 'discontinued';
  bool get isUpcoming => status == 'upcoming';
  bool get isElectric =>
      fuelTypes.any((f) => f.toLowerCase().contains('electric'));
  bool get isHybrid =>
      fuelTypes.any((f) => f.toLowerCase().contains('hybrid'));

  double? get minPrice => variants.isEmpty
      ? null
      : variants.map((v) => v.price).reduce((a, b) => a < b ? a : b);
  double? get maxPrice => variants.isEmpty
      ? null
      : variants.map((v) => v.price).reduce((a, b) => a > b ? a : b);

  // Typed views over keySpecs (null => not verified => "Not specified").
  String? get engine => keySpecs['engine'] as String?;
  String? get power => keySpecs['power'] as String?;
  String? get torque => keySpecs['torque'] as String?;
  String? get safetyRating => keySpecs['safetyRating'] as String?;
  double? get mileageKmL => (keySpecs['mileageKmL'] as num?)?.toDouble();
  double? get fuelEconomyL100km =>
      (keySpecs['fuelEconomyL100km'] as num?)?.toDouble();
  double? get evRangeKm => (keySpecs['evRangeKm'] as num?)?.toDouble();
  double? get bootSpaceL =>
      ((keySpecs['bootSpaceL'] ?? keySpecs['cargoL']) as num?)?.toDouble();
  double? get groundClearanceMm =>
      (keySpecs['groundClearanceMm'] as num?)?.toDouble();

  /// Best (highest) km/l across variants/model specs — used for ranking.
  double? get bestMileageKmL {
    final vals = <double>[
      if (mileageKmL != null) mileageKmL!,
      for (final v in variants)
        if (v.mileageKmL != null) v.mileageKmL!,
    ];
    if (vals.isEmpty) return null;
    return vals.reduce((a, b) => a > b ? a : b);
  }

  /// Canada economy expressed as km/l for cross-display (lower L/100km wins).
  double? get bestEconomyKmL {
    if (country == 'IN') return bestMileageKmL;
    final vals = <double>[
      if (fuelEconomyL100km != null && fuelEconomyL100km! > 0)
        100 / fuelEconomyL100km!,
      for (final v in variants)
        if (v.fuelEconomyL100km != null && v.fuelEconomyL100km! > 0)
          100 / v.fuelEconomyL100km!,
    ];
    if (vals.isEmpty) return null;
    return vals.reduce((a, b) => a > b ? a : b);
  }
}

class Catalogue {
  final Map<String, List<CarModel>> byCountry;
  const Catalogue(this.byCountry);

  List<CarModel> models(String country) => byCountry[country] ?? const [];

  CarModel? byId(String country, String id) {
    for (final m in models(country)) {
      if (m.id == id) return m;
    }
    return null;
  }

  static Future<Catalogue> loadBundled() async {
    final out = <String, List<CarModel>>{};
    for (final entry in {'IN': 'assets/data/india.json', 'CA': 'assets/data/canada.json'}
        .entries) {
      final raw = await rootBundle.loadString(entry.value);
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      out[entry.key] = ((decoded['models'] as List?) ?? [])
          .map((e) => CarModel.fromJson((e as Map).cast<String, dynamic>(), entry.key))
          .toList();
    }
    return Catalogue(out);
  }

  /// Parse a backend response of the same shape as the bundled files.
  static Catalogue fromApiJson(Map<String, dynamic> decoded) {
    final country = (decoded['country'] as String?) ?? 'IN';
    return Catalogue({
      country: ((decoded['models'] as List?) ?? [])
          .map((e) => CarModel.fromJson((e as Map).cast<String, dynamic>(), country))
          .toList(),
    });
  }
}

// ---------- Formatting ----------

String fmtMoney(double? v, String country) {
  if (v == null) return 'Not specified';
  if (country == 'IN') return '₹${_indianGrouping(v.round())}';
  return '\$${_westernGrouping(v.round())}';
}

String _westernGrouping(int n) {
  final s = n.toString();
  final buf = StringBuffer();
  for (var i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) buf.write(',');
    buf.write(s[i]);
  }
  return buf.toString();
}

String _indianGrouping(int n) {
  final s = n.toString();
  if (s.length <= 3) return s;
  final head = s.substring(0, s.length - 3);
  final tail = s.substring(s.length - 3);
  final buf = StringBuffer();
  for (var i = 0; i < head.length; i++) {
    if (i > 0 && (head.length - i) % 2 == 0) buf.write(',');
    buf.write(head[i]);
  }
  return '$buf,$tail';
}

String fmtNum(double? v, {int digits = 1}) =>
    v == null ? 'Not specified' : v.toStringAsFixed(digits);

String specOrNull(Object? v) =>
    (v == null || (v is String && v.trim().isEmpty)) ? 'Not specified' : '$v';

// ---------- Price breakups (estimates are labelled as such in the UI) ----------

class IndiaBreakup {
  final double exShowroom, roadTax, insurance, registration, onRoad;
  const IndiaBreakup(this.exShowroom, this.roadTax, this.insurance,
      this.registration, this.onRoad);
}

/// India on-road ESTIMATE: road tax % and insurance % are adjustable defaults,
/// not state-specific official figures.
IndiaBreakup indiaOnRoad(double exShowroom,
    {double roadTaxPct = 10, double insurancePct = 4.5, double registration = 6000}) {
  final tax = exShowroom * roadTaxPct / 100;
  final ins = exShowroom * insurancePct / 100;
  return IndiaBreakup(
      exShowroom, tax, ins, registration, exShowroom + tax + ins + registration);
}

/// Canadian provincial sales-tax rates (GST + PST/HST/QST), as commonly
/// published. Used for ESTIMATES only.
const Map<String, double> kCanadaTaxRates = {
  'Alberta (GST 5%)': 5.0,
  'British Columbia (GST 5% + PST 7%)': 12.0,
  'Manitoba (GST 5% + PST 7%)': 12.0,
  'New Brunswick (HST 15%)': 15.0,
  'Newfoundland & Labrador (HST 15%)': 15.0,
  'Nova Scotia (HST 14%)': 14.0,
  'Ontario (HST 13%)': 13.0,
  'Prince Edward Island (HST 15%)': 15.0,
  'Quebec (GST 5% + QST 9.975%)': 14.975,
  'Saskatchewan (GST 5% + PST 6%)': 11.0,
  'Territories (GST 5%)': 5.0,
};

class CanadaBreakup {
  final double msrp, freightPdi, fees, tax, onRoad;
  final bool freightIsEstimate;
  const CanadaBreakup(this.msrp, this.freightPdi, this.fees, this.tax,
      this.onRoad, this.freightIsEstimate);
}

/// Canada on-road ESTIMATE: MSRP + freight/PDI (published figure when the
/// catalogue has one, otherwise a labelled estimate) + standard fees + tax.
CanadaBreakup canadaOnRoad(double msrp, double? freightPdi, double taxPct,
    {double fees = 125}) {
  final freightIsEstimate = freightPdi == null;
  final freight = freightPdi ?? 2095;
  final taxable = msrp + freight + fees;
  final tax = taxable * taxPct / 100;
  return CanadaBreakup(msrp, freight, fees, tax, taxable + tax, freightIsEstimate);
}
