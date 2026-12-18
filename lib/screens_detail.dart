// Vehicle detail: overview, variant pricing with on-road breakup, specs,
// features, ownership notes. Anything unverified reads "Not specified".

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'data.dart';
import 'store.dart';
import 'widgets.dart';

void openCarDetail(BuildContext context, AppState state, CarModel car) {
  state.markViewed(car.id);
  Navigator.push(
    context,
    MaterialPageRoute(builder: (_) => CarDetailScreen(state: state, car: car)),
  );
}

class CarDetailScreen extends StatefulWidget {
  final AppState state;
  final CarModel car;
  const CarDetailScreen({super.key, required this.state, required this.car});
  @override
  State<CarDetailScreen> createState() => _CarDetailScreenState();
}

class _CarDetailScreenState extends State<CarDetailScreen> {
  int _variantIdx = 0;
  double _roadTaxPct = 10;
  double _insurancePct = 4.5;

  CarModel get car => widget.car;
  AppState get state => widget.state;
  Variant get variant => car.variants[_variantIdx.clamp(0, car.variants.length - 1)];

  @override
  Widget build(BuildContext context) {
    final country = car.country;
    return Scaffold(
      appBar: AppBar(
        title: Text(car.fullName, style: const TextStyle(fontSize: 16)),
        actions: [
          IconButton(
            icon: Icon(state.isFavourite(car.id)
                ? Icons.favorite
                : Icons.favorite_border),
            onPressed: () => state.toggleFavourite(car.id),
          ),
          IconButton(
            icon: const Icon(Icons.share),
            onPressed: _share,
          ),
        ],
      ),
      body: ListView(
        children: [
          CarVisual(car: car, height: 170),
          if (car.imageLicense != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 6, 16, 0),
              child: Text(
                'Photo: ${car.imageCredit != null && car.imageCredit!.isNotEmpty ? car.imageCredit : 'Wikimedia Commons'}'
                ' · ${car.imageLicense} · Wikimedia Commons.'
                ' Representative photo — year/trim may differ.',
                style: const TextStyle(color: Colors.white38, fontSize: 10),
              ),
            ),
          if (car.imageInteriorAsset != null &&
              car.imageInteriorAsset!.isNotEmpty) ...[
            const Padding(
              padding: EdgeInsets.fromLTRB(16, 16, 16, 6),
              child: Text('Interior',
                  style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFFC9A227))),
            ),
            Image.asset(
              'assets/images/${car.imageInteriorAsset}',
              height: 190,
              width: double.infinity,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => const SizedBox.shrink(),
            ),
            if (car.imageInteriorLicense != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 6, 16, 0),
                child: Text(
                  'Interior photo: ${car.imageInteriorCredit != null && car.imageInteriorCredit!.isNotEmpty ? car.imageInteriorCredit : 'Wikimedia Commons'}'
                  ' · ${car.imageInteriorLicense} · Wikimedia Commons.'
                  ' Representative photo — year/trim may differ.',
                  style: const TextStyle(color: Colors.white38, fontSize: 10),
                ),
              ),
          ],
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('${car.fullName} (${car.year})',
                    style: const TextStyle(
                        fontSize: 20, fontWeight: FontWeight.bold)),
                const SizedBox(height: 4),
                Text(
                  '${car.bodyType} • ${car.seating} seats • '
                  '${car.fuelTypes.join(', ')} • ${car.transmissions.join(', ')}'
                  '${car.driveTrain != null ? ' • ${car.driveTrain}' : ''}',
                  style: const TextStyle(color: Colors.white70),
                ),
                if (car.isDiscontinued)
                  const Padding(
                    padding: EdgeInsets.only(top: 8),
                    child: Text(
                      'This model is discontinued. Prices shown are the last '
                      'recorded figures — not current offers.',
                      style: TextStyle(color: Colors.redAccent, fontSize: 12),
                    ),
                  ),
                const SizedBox(height: 10),
                Text(car.overview),
              ],
            ),
          ),
          const SectionTitle('Variants & pricing'),
          _pricingCard(),
          const SectionTitle('Key specifications'),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Column(
              children: [
                SpecRow('Engine', specOrNull(car.engine)),
                SpecRow('Power', specOrNull(car.power)),
                SpecRow('Torque', specOrNull(car.torque)),
                if (country == 'IN')
                  SpecRow('Mileage (ARAI)',
                      car.mileageKmL == null ? 'Not specified' : '${fmtNum(car.mileageKmL)} km/l'),
                if (country == 'CA')
                  SpecRow('Fuel economy',
                      car.fuelEconomyL100km == null ? 'Not specified' : '${fmtNum(car.fuelEconomyL100km)} L/100 km (${fmtNum(car.bestEconomyKmL)} km/l)'),
                if (car.isElectric)
                  SpecRow('EV range',
                      car.evRangeKm == null ? 'Not specified' : '${fmtNum(car.evRangeKm, digits: 0)} km'),
                SpecRow('Safety rating', specOrNull(car.safetyRating)),
                SpecRow('Boot / cargo space',
                    car.bootSpaceL == null ? 'Not specified' : '${fmtNum(car.bootSpaceL, digits: 0)} L'),
                SpecRow('Ground clearance',
                    car.groundClearanceMm == null ? 'Not specified' : '${fmtNum(car.groundClearanceMm, digits: 0)} mm'),
                SpecRow('Seating', '${car.seating}'),
                SpecRow('Drive', specOrNull(car.driveTrain)),
              ],
            ),
          ),
          const SectionTitle('Colours'),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: car.colors.isEmpty
                ? const Column(
                    children: [
                      SpecRow('Exterior colours', 'Not specified'),
                    ],
                  )
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          for (final c in car.colors)
                            ColorOptionChip(colorName: c),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Official colour names — source: '
                        '${car.colorsSourceName}. Swatches are indicative only.',
                        style: const TextStyle(
                            fontSize: 12, color: Colors.white54),
                      ),
                    ],
                  ),
          ),
          if (car.features.isNotEmpty) ...[
            const SectionTitle('Features (as listed by source)'),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  for (final f in car.features) Chip(label: Text(f)),
                ],
              ),
            ),
          ],
          const SectionTitle('Ownership & warranty'),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 16),
            child: Column(
              children: [
                SpecRow('Warranty',
                    'Not specified in the verified sources — confirm with the manufacturer/dealer.'),
                SpecRow('Running costs',
                    'Use the Calculators tab for EMI, fuel/EV cost and 3–5 year ownership estimates.'),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    icon: Icon(state.isWatching(car.id)
                        ? Icons.notifications_active
                        : Icons.notifications_none),
                    label: Text(state.isWatching(car.id)
                        ? 'Watching prices'
                        : 'Watch for price updates'),
                    onPressed: () => state.toggleWatch(car.id),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  Widget _pricingCard() {
    final country = car.country;
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                for (var i = 0; i < car.variants.length; i++)
                  ChoiceChip(
                    label: Text(car.variants[i].name),
                    selected: i == _variantIdx,
                    onSelected: (_) => setState(() => _variantIdx = i),
                  ),
              ],
            ),
            const Divider(height: 22),
            SpecRow('Variant', variant.name),
            SpecRow('Transmission', specOrNull(variant.transmission)),
            SpecRow('Fuel', specOrNull(variant.fuel)),
            SpecRow('Engine', specOrNull(variant.engine)),
            if (variant.mileageKmL != null)
              SpecRow('Mileage', '${fmtNum(variant.mileageKmL)} km/l'),
            if (variant.fuelEconomyL100km != null)
              SpecRow('Fuel economy', '${fmtNum(variant.fuelEconomyL100km)} L/100 km'),
            const Divider(height: 22),
            if (country == 'IN') ..._indiaBreakup() else ..._canadaBreakup(),
            const SizedBox(height: 10),
            Text(
              'Source: ${car.sourceName} • Prices verified ${car.priceVerifiedDate}\n'
              '${car.sourceUrl}',
              style: const TextStyle(fontSize: 11, color: Colors.white38),
            ),
            if (car.priceNote != null)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(car.priceNote!,
                    style:
                        const TextStyle(fontSize: 11, color: Colors.white54)),
              ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: FilledButton.icon(
                    icon: const Icon(Icons.compare_arrows),
                    label: const Text('Add to compare'),
                    onPressed: _addToCompare,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  List<Widget> _indiaBreakup() {
    final b = indiaOnRoad(variant.price,
        roadTaxPct: _roadTaxPct, insurancePct: _insurancePct);
    return [
      SpecRow('Ex-showroom price', fmtMoney(b.exShowroom, 'IN')),
      SpecRow('Road tax (est. ${_roadTaxPct.toStringAsFixed(0)}%)',
          fmtMoney(b.roadTax, 'IN')),
      SpecRow('Insurance (est. ${_insurancePct.toStringAsFixed(1)}%)',
          fmtMoney(b.insurance, 'IN')),
      SpecRow('Registration & handling (est.)', fmtMoney(b.registration, 'IN')),
      const Divider(height: 18),
      SpecRow('Estimated on-road price', fmtMoney(b.onRoad, 'IN')),
      const Text(
        'On-road figures are estimates — road tax varies by state. Adjust:',
        style: TextStyle(fontSize: 11, color: Colors.white54),
      ),
      Row(
        children: [
          const Text('Road tax %', style: TextStyle(fontSize: 12)),
          Expanded(
            child: Slider(
              value: _roadTaxPct,
              min: 5,
              max: 20,
              divisions: 30,
              onChanged: (v) => setState(() => _roadTaxPct = v),
            ),
          ),
          Text('${_roadTaxPct.toStringAsFixed(0)}%'),
        ],
      ),
      Row(
        children: [
          const Text('Insurance %', style: TextStyle(fontSize: 12)),
          Expanded(
            child: Slider(
              value: _insurancePct,
              min: 2,
              max: 8,
              divisions: 24,
              onChanged: (v) => setState(() => _insurancePct = v),
            ),
          ),
          Text('${_insurancePct.toStringAsFixed(1)}%'),
        ],
      ),
    ];
  }

  List<Widget> _canadaBreakup() {
    final rate = kCanadaTaxRates[state.canadaProvince] ?? 13.0;
    final b = canadaOnRoad(variant.price, car.freightPdi, rate);
    return [
      SpecRow('Base MSRP', fmtMoney(b.msrp, 'CA')),
      SpecRow(
          b.freightIsEstimate ? 'Freight & PDI (est.)' : 'Freight & PDI',
          fmtMoney(b.freightPdi, 'CA')),
      SpecRow('A/C tax & fees (est.)', fmtMoney(b.fees, 'CA')),
      SpecRow('Tax — ${state.canadaProvince}', fmtMoney(b.tax, 'CA')),
      const Divider(height: 18),
      SpecRow('Estimated on-road price', fmtMoney(b.onRoad, 'CA')),
      const SizedBox(height: 6),
      DropdownButton<String>(
        value: state.canadaProvince,
        isExpanded: true,
        items: [
          for (final p in kCanadaTaxRates.keys)
            DropdownMenuItem(value: p, child: Text(p)),
        ],
        onChanged: (v) => setState(() => state.setProvince(v!)),
      ),
      const Text(
        'On-road figures are estimates. Tesla/other direct prices may already '
        'include some fees — see the price note above.',
        style: TextStyle(fontSize: 11, color: Colors.white54),
      ),
    ];
  }

  void _addToCompare() {
    final ok = state.addToCompare(CompareEntry(car.id, variant.name));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(ok
            ? '${car.fullName} ${variant.name} added to compare'
            : 'Compare holds up to 4 cars from one country — remove one first.'),
      ),
    );
  }

  void _share() {
    final text = StringBuffer()
      ..writeln('${car.fullName} (${car.year}) — AviksPro Car Explorer')
      ..writeln('Price: ${fmtMoney(car.minPrice, car.country)}'
          '${car.country == 'IN' ? ' ex-showroom' : ' MSRP'} onwards')
      ..writeln('Body: ${car.bodyType} • Fuel: ${car.fuelTypes.join(', ')}')
      ..writeln('Verified ${car.priceVerifiedDate} • Source: ${car.sourceName}')
      ..writeln(car.sourceUrl);
    Clipboard.setData(ClipboardData(text: text.toString()));
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Car summary copied — paste anywhere to share.')),
    );
  }
}
