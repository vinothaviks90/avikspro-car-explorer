// Compare (up to 4 variants, best-value highlighting) and the Tools tab:
// recommendation engine + EMI / fuel / EV / total-ownership calculators.

import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'data.dart';
import 'store.dart';
import 'widgets.dart';
import 'screens_explore.dart' show safetyStars;

// ---------------- Compare ----------------

class _Col {
  final CarModel car;
  final Variant variant;
  _Col(this.car, this.variant);
}

class CompareScreen extends StatefulWidget {
  final AppState state;
  final Catalogue catalogue;
  const CompareScreen({super.key, required this.state, required this.catalogue});
  @override
  State<CompareScreen> createState() => _CompareScreenState();
}

class _CompareScreenState extends State<CompareScreen> {
  bool _hideIdentical = false;

  @override
  Widget build(BuildContext context) {
    final state = widget.state;
    final cols = <_Col>[];
    for (final e in state.compare) {
      final car = widget.catalogue.byId(state.country, e.modelId);
      if (car == null) continue;
      final v = car.variants.firstWhere((x) => x.name == e.variantName,
          orElse: () => car.variants.first);
      cols.add(_Col(car, v));
    }
    return Scaffold(
      appBar: AppBar(
        title: const Text('Compare cars'),
        actions: [
          if (cols.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.share),
              tooltip: 'Copy comparison',
              onPressed: () => _share(cols),
            ),
          if (cols.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.delete_sweep),
              tooltip: 'Clear all',
              onPressed: state.clearCompare,
            ),
        ],
      ),
      body: cols.isEmpty
          ? const Center(
              child: Padding(
                padding: EdgeInsets.all(28),
                child: Text(
                  'No cars in the compare tray yet.\n\nOpen any car and tap '
                  '"Add to compare" — you can compare up to 4 variants side '
                  'by side (one country at a time).',
                  textAlign: TextAlign.center,
                ),
              ),
            )
          : Column(
              children: [
                SwitchListTile(
                  title: const Text('Hide identical rows'),
                  value: _hideIdentical,
                  onChanged: (v) => setState(() => _hideIdentical = v),
                ),
                Expanded(child: _table(cols)),
              ],
            ),
    );
  }

  Widget _table(List<_Col> cols) {
    final country = widget.state.country;
    // Row definition: label, value fn (display), numeric fn (for best), higherBetter
    final rows = <(String, String Function(_Col), double? Function(_Col), bool)>[
      ('Price', (c) => fmtMoney(c.variant.price, country),
          (c) => c.variant.price, false),
      ('On-road (est.)', (c) => fmtMoney(_onRoad(c), country),
          (c) => _onRoad(c), false),
      ('Body type', (c) => c.car.bodyType, (_) => null, true),
      ('Fuel', (c) => c.variant.fuel ?? c.car.fuelTypes.join('/'),
          (_) => null, true),
      ('Transmission', (c) => specOrNull(c.variant.transmission),
          (_) => null, true),
      ('Engine', (c) => specOrNull(c.variant.engine ?? c.car.engine),
          (_) => null, true),
      ('Power', (c) => specOrNull(c.car.power), (_) => null, true),
      ('Mileage / economy',
          (c) => c.variant.mileageKmL != null
              ? '${fmtNum(c.variant.mileageKmL)} km/l'
              : c.variant.fuelEconomyL100km != null
                  ? '${fmtNum(c.variant.fuelEconomyL100km)} L/100 km'
                  : 'Not specified',
          (c) => c.car.bestEconomyKmL, true),
      ('EV range',
          (c) => c.car.evRangeKm == null
              ? 'Not specified'
              : '${fmtNum(c.car.evRangeKm, digits: 0)} km',
          (c) => c.car.evRangeKm, true),
      ('Safety rating', (c) => specOrNull(c.car.safetyRating),
          (c) => safetyStars(c.car.safetyRating), true),
      ('Boot / cargo',
          (c) => c.car.bootSpaceL == null
              ? 'Not specified'
              : '${fmtNum(c.car.bootSpaceL, digits: 0)} L',
          (c) => c.car.bootSpaceL, true),
      ('Seats', (c) => '${c.car.seating}', (c) => c.car.seating.toDouble(),
          true),
      ('Year', (c) => '${c.car.year}', (c) => c.car.year.toDouble(), true),
      ('Status', (c) => c.car.status, (_) => null, true),
    ];

    final visible = rows.where((r) {
      if (!_hideIdentical) return true;
      final vals = cols.map(r.$2).toSet();
      return vals.length > 1;
    }).toList();

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: SingleChildScrollView(
        child: DataTable(
          columns: [
            const DataColumn(label: Text('')),
            for (final c in cols)
              DataColumn(
                label: SizedBox(
                  width: 130,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('${c.car.fullName}\n${c.variant.name}',
                          style: const TextStyle(
                              fontWeight: FontWeight.bold, fontSize: 12)),
                      IconButton(
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(),
                        icon: const Icon(Icons.close, size: 16),
                        onPressed: () => widget.state.removeFromCompare(
                            CompareEntry(c.car.id, c.variant.name)),
                      ),
                    ],
                  ),
                ),
              ),
          ],
          rows: [
            for (final r in visible)
              DataRow(cells: [
                DataCell(Text(r.$1,
                    style: const TextStyle(color: Colors.white54))),
                for (final c in cols)
                  DataCell(Text(
                    r.$2(c),
                    style: TextStyle(
                      fontWeight:
                          _isBest(r, c, cols) ? FontWeight.bold : null,
                      color: _isBest(r, c, cols) ? kGoldSoft : null,
                    ),
                  )),
              ]),
          ],
        ),
      ),
    );
  }

  double _onRoad(_Col c) {
    if (c.car.country == 'IN') {
      return indiaOnRoad(c.variant.price).onRoad;
    }
    final rate = kCanadaTaxRates[widget.state.canadaProvince] ?? 13.0;
    return canadaOnRoad(c.variant.price, c.car.freightPdi, rate).onRoad;
  }

  bool _isBest((String, String Function(_Col), double? Function(_Col), bool) r,
      _Col c, List<_Col> cols) {
    final nums = cols.map(r.$3).whereType<double>().toList();
    if (nums.length < 2) return false;
    final mine = r.$3(c);
    if (mine == null) return false;
    final best = r.$4 ? nums.reduce(math.max) : nums.reduce(math.min);
    return mine == best && nums.toSet().length > 1;
  }

  void _share(List<_Col> cols) {
    final country = widget.state.country;
    final buf = StringBuffer('Comparison — AviksPro Car Explorer\n');
    for (final c in cols) {
      buf.writeln(
          '• ${c.car.fullName} ${c.variant.name}: ${fmtMoney(c.variant.price, country)}'
          ' (${country == 'IN' ? 'ex-showroom' : 'MSRP'}), '
          '${c.variant.fuel ?? ''} ${c.variant.transmission ?? ''}');
    }
    Clipboard.setData(ClipboardData(text: buf.toString()));
    ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Comparison copied — paste to share.')));
  }
}

// ---------------- Tools (recommend + calculators) ----------------

class ToolsScreen extends StatefulWidget {
  final AppState state;
  final List<CarModel> cars;
  const ToolsScreen({super.key, required this.state, required this.cars});
  @override
  State<ToolsScreen> createState() => _ToolsScreenState();
}

class _ToolsScreenState extends State<ToolsScreen> {
  int _seg = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Recommendations & Calculators')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: SegmentedButton<int>(
              segments: const [
                ButtonSegment(value: 0, label: Text('Recommend')),
                ButtonSegment(value: 1, label: Text('EMI')),
                ButtonSegment(value: 2, label: Text('Fuel / EV')),
                ButtonSegment(value: 3, label: Text('Ownership')),
              ],
              selected: {_seg},
              onSelectionChanged: (s) => setState(() => _seg = s.first),
            ),
          ),
          Expanded(
            child: switch (_seg) {
              0 => RecommendView(
                  key: ValueKey('rec-${widget.state.country}'),
                  state: widget.state,
                  cars: widget.cars),
              1 => EmiView(
                  key: ValueKey('emi-${widget.state.country}'),
                  state: widget.state),
              2 => FuelEvView(
                  key: ValueKey('fuel-${widget.state.country}'),
                  state: widget.state),
              _ => TcoView(
                  key: ValueKey('tco-${widget.state.country}'),
                  state: widget.state),
            },
          ),
        ],
      ),
    );
  }
}

class RecommendView extends StatefulWidget {
  final AppState state;
  final List<CarModel> cars;
  const RecommendView({super.key, required this.state, required this.cars});
  @override
  State<RecommendView> createState() => _RecommendViewState();
}

class _RecommendViewState extends State<RecommendView> {
  double? _budget;
  final Set<String> _bodies = {};
  final Set<String> _fuels = {};
  int _seats = 5;
  String _priority = 'Balanced';
  List<(CarModel, double, List<String>, List<String>)>? _results;

  @override
  Widget build(BuildContext context) {
    final country = widget.state.country;
    final prices = widget.cars.map((c) => c.minPrice ?? 0).toList();
    final lo = prices.isEmpty ? 0.0 : prices.reduce(math.min);
    // Owner-set budget caps (same as the Explore price filter):
    // Canada up to $150,000, India up to ₹30,00,000.
    final hi = country == 'CA' ? 150000.0 : 3000000.0;
    _budget ??= hi;
    final bodies = <String>{for (final c in widget.cars) c.bodyType}.toList()
      ..sort();
    final fuels = <String>{for (final c in widget.cars) ...c.fuelTypes}.toList()
      ..sort();

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const Text(
          'Tell me what matters — I rank the verified catalogue against it. '
          'In plain words: pick a budget, the kind of car, fuel and seats, '
          'then what you care about most.',
        ),
        const SizedBox(height: 14),
        Text('Budget (starting price up to ${fmtMoney(_budget, country)})',
            style: const TextStyle(fontWeight: FontWeight.bold)),
        Slider(
          value: _budget!.clamp(lo, hi <= lo ? lo + 1 : hi),
          min: lo,
          max: hi <= lo ? lo + 1 : hi,
          divisions: 40,
          onChanged: (v) => setState(() => _budget = v),
        ),
        const Text('Body type', style: TextStyle(fontWeight: FontWeight.bold)),
        Wrap(spacing: 8, children: [
          for (final b in bodies)
            FilterChip(
              label: Text(b),
              selected: _bodies.contains(b),
              onSelected: (on) =>
                  setState(() => on ? _bodies.add(b) : _bodies.remove(b)),
            ),
        ]),
        const SizedBox(height: 10),
        const Text('Fuel', style: TextStyle(fontWeight: FontWeight.bold)),
        Wrap(spacing: 8, children: [
          for (final f in fuels)
            FilterChip(
              label: Text(f),
              selected: _fuels.contains(f),
              onSelected: (on) =>
                  setState(() => on ? _fuels.add(f) : _fuels.remove(f)),
            ),
        ]),
        const SizedBox(height: 10),
        Row(
          children: [
            const Text('Seats needed: ',
                style: TextStyle(fontWeight: FontWeight.bold)),
            DropdownButton<int>(
              value: _seats,
              items: [
                for (final n in [2, 4, 5, 6, 7, 8, 9])
                  DropdownMenuItem(value: n, child: Text('$n')),
              ],
              onChanged: (v) => setState(() => _seats = v ?? 5),
            ),
            const SizedBox(width: 18),
            const Text('Priority: ',
                style: TextStyle(fontWeight: FontWeight.bold)),
            DropdownButton<String>(
              value: _priority,
              items: [
                for (final p in [
                  'Balanced',
                  'Lowest price',
                  'Fuel economy',
                  'Safety',
                  'Space'
                ])
                  DropdownMenuItem(value: p, child: Text(p)),
              ],
              onChanged: (v) => setState(() => _priority = v ?? 'Balanced'),
            ),
          ],
        ),
        const SizedBox(height: 14),
        FilledButton.icon(
          icon: const Icon(Icons.auto_awesome),
          label: const Text('Find my matches'),
          onPressed: _run,
        ),
        if (_results != null) ...[
          const SizedBox(height: 16),
          if (_results!.isEmpty)
            const Text('No cars fit that budget and seat count. '
                'Try raising the budget or lowering seats.'),
          for (final (car, score, pros, cons) in _results!)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('${car.fullName} (${car.year}) — match ${score.round()}%',
                        style: const TextStyle(fontWeight: FontWeight.bold)),
                    Text(
                        'From ${fmtMoney(car.minPrice, country)} • '
                        '${car.bodyType} • ${car.fuelTypes.join('/')}',
                        style: const TextStyle(
                            fontSize: 12, color: Colors.white60)),
                    for (final p in pros)
                      Text('＋ $p',
                          style: const TextStyle(
                              fontSize: 12, color: Colors.greenAccent)),
                    for (final c in cons)
                      Text('－ $c',
                          style: const TextStyle(
                              fontSize: 12, color: Colors.orangeAccent)),
                  ],
                ),
              ),
            ),
        ],
      ],
    );
  }

  void _run() {
    final budget = _budget ?? double.infinity;
    final pool = widget.cars.where((c) {
      if (c.isDiscontinued) return false;
      if (c.minPrice == null || c.minPrice! > budget) return false;
      if (_bodies.isNotEmpty && !_bodies.contains(c.bodyType)) return false;
      if (_fuels.isNotEmpty && !c.fuelTypes.any(_fuels.contains)) {
        return false;
      }
      if (c.seating < _seats) return false;
      return true;
    }).toList();

    final maxEco = pool
        .map((c) => c.bestEconomyKmL ?? 0)
        .fold<double>(0.0, (a, b) => a > b ? a : b);
    final maxBoot = pool.map((c) => c.bootSpaceL ?? 0).fold<double>(0.0, (a, b) => a > b ? a : b);
    final minP = pool.map((c) => c.minPrice ?? budget).fold<double>(budget, (a, b) => a < b ? a : b);

    final scored = <(CarModel, double, List<String>, List<String>)>[];
    for (final c in pool) {
      var s = 40.0;
      final pros = <String>[];
      final cons = <String>[];
      // price score 0..25 (cheaper = better)
      final priceScore = budget > minP
          ? 25 * (1 - ((c.minPrice! - minP) / (budget - minP)).clamp(0, 1))
          : 25.0;
      // economy 0..20
      final eco = c.bestEconomyKmL;
      final ecoScore = (eco != null && maxEco > 0) ? 20 * eco / maxEco : 0.0;
      // safety 0..15
      final stars = safetyStars(c.safetyRating);
      final safeScore = stars != null ? 3 * stars : 0.0;
      // space 0..10
      final spaceScore =
          (c.bootSpaceL != null && maxBoot > 0) ? 10 * c.bootSpaceL! / maxBoot : 0.0;
      switch (_priority) {
        case 'Lowest price':
          s += priceScore * 1.6 + ecoScore + safeScore + spaceScore;
          break;
        case 'Fuel economy':
          s += priceScore + ecoScore * 1.8 + safeScore + spaceScore;
          break;
        case 'Safety':
          s += priceScore + ecoScore + safeScore * 2.2 + spaceScore;
          break;
        case 'Space':
          s += priceScore + ecoScore + safeScore + spaceScore * 2.2;
          break;
        default:
          s += priceScore + ecoScore + safeScore + spaceScore;
      }
      if (c.minPrice == minP) pros.add('Lowest starting price in these matches');
      if (eco != null && eco == maxEco && maxEco > 0) {
        pros.add('Best fuel economy here (${fmtNum(eco)} km/l)');
      }
      if (stars != null && stars >= 5) pros.add('${fmtNum(stars, digits: 0)}-star safety rating');
      if (c.bootSpaceL != null && c.bootSpaceL == maxBoot && maxBoot > 0) {
        pros.add('Largest boot/cargo space (${fmtNum(c.bootSpaceL, digits: 0)} L)');
      }
      if (c.isElectric) pros.add('Electric — low running cost, zero tailpipe emissions');
      if (c.isHybrid) pros.add('Hybrid — petrol backup with electric efficiency');
      if (stars == null) cons.add('No verified safety rating published');
      if (eco == null && !c.isElectric) cons.add('Fuel economy not verified');
      if (c.minPrice == pool.map((x) => x.minPrice ?? 0).fold<double>(0.0, (a, b) => a > b ? a : b)) {
        cons.add('Highest price in these matches');
      }
      if (pros.isEmpty) pros.add('Meets your budget, body, fuel and seat needs');
      scored.add((c, s.clamp(0, 100), pros, cons));
    }
    scored.sort((a, b) => b.$2.compareTo(a.$2));
    setState(() => _results = scored.take(8).toList());
  }
}

// ---------------- Calculators ----------------

class _NumField extends StatelessWidget {
  final String label;
  final TextEditingController controller;
  final String? suffix;
  const _NumField(this.label, this.controller, {this.suffix});
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextField(
        controller: controller,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        decoration: InputDecoration(
          labelText: label,
          suffixText: suffix,
          border: const OutlineInputBorder(),
          isDense: true,
        ),
      ),
    );
  }
}

double _num(TextEditingController c, double fallback) =>
    double.tryParse(c.text.replaceAll(',', '')) ?? fallback;

class EmiView extends StatefulWidget {
  final AppState state;
  const EmiView({super.key, required this.state});
  @override
  State<EmiView> createState() => _EmiViewState();
}

class _EmiViewState extends State<EmiView> {
  late final _price = TextEditingController(
      text: widget.state.isIndia ? '900000' : '38000');
  late final _down = TextEditingController(
      text: widget.state.isIndia ? '100000' : '5000');
  late final _rate = TextEditingController(text: '9');
  late final _years = TextEditingController(text: '5');

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: Listenable.merge([_price, _down, _rate, _years]),
      builder: (context, _) => _content(context),
    );
  }

  Widget _content(BuildContext context) {
    final country = widget.state.country;
    final price = _num(_price, 0);
    final down = _num(_down, 0);
    final rate = _num(_rate, 0) / 100 / 12;
    final months = (_num(_years, 5) * 12).round();
    final principal = math.max(0.0, price - down);
    final emi = rate == 0
        ? (months > 0 ? principal / months : 0.0)
        : principal * rate * math.pow(1 + rate, months) /
            (math.pow(1 + rate, months) - 1);
    final total = emi * months;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _NumField('On-road price', _price),
        _NumField('Down payment', _down),
        _NumField('Interest rate', _rate, suffix: '% / yr'),
        _NumField('Tenure', _years, suffix: 'years'),
        const Divider(),
        SpecRow('Loan amount', fmtMoney(principal, country)),
        SpecRow('Monthly EMI', fmtMoney(emi.isFinite ? emi : 0, country)),
        SpecRow('Total interest', fmtMoney(math.max(0.0, total - principal), country)),
        SpecRow('Total paid', fmtMoney(down + total, country)),
        const Text('Standard amortising-loan formula; bank offers vary.',
            style: TextStyle(fontSize: 11, color: Colors.white38)),
      ],
    );
  }
}

class FuelEvView extends StatefulWidget {
  final AppState state;
  const FuelEvView({super.key, required this.state});
  @override
  State<FuelEvView> createState() => _FuelEvViewState();
}

class _FuelEvViewState extends State<FuelEvView> {
  late final _km = TextEditingController(text: '1200');
  late final _eco = TextEditingController(
      text: widget.state.isIndia ? '18' : '7.5');
  bool _perLitre = true; // true: km/l input; false: L/100 km input
  late final _fuelPrice = TextEditingController(
      text: widget.state.isIndia ? '105' : '1.65');
  late final _kwh = TextEditingController(text: '16');
  late final _elecPrice = TextEditingController(
      text: widget.state.isIndia ? '8' : '0.14');

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation:
          Listenable.merge([_km, _eco, _fuelPrice, _kwh, _elecPrice]),
      builder: (context, _) => _content(context),
    );
  }

  Widget _content(BuildContext context) {
    final country = widget.state.country;
    final kmMonth = _num(_km, 0);
    final ecoIn = _num(_eco, 0);
    final kmL = _perLitre ? ecoIn : (ecoIn > 0 ? 100 / ecoIn : 0.0);
    final fuelMonth = kmL > 0 ? kmMonth / kmL * _num(_fuelPrice, 0) : 0.0;
    final evMonth = kmMonth / 100 * _num(_kwh, 0) * _num(_elecPrice, 0);
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _NumField('Distance driven', _km, suffix: 'km / month'),
        Row(
          children: [
            Expanded(child: _NumField('Fuel economy', _eco)),
            const SizedBox(width: 10),
            DropdownButton<bool>(
              value: _perLitre,
              items: const [
                DropdownMenuItem(value: true, child: Text('km/l')),
                DropdownMenuItem(value: false, child: Text('L/100 km')),
              ],
              onChanged: (v) => setState(() => _perLitre = v ?? true),
            ),
          ],
        ),
        _NumField('Fuel price', _fuelPrice,
            suffix: widget.state.isIndia ? '₹ / litre' : '\$ / litre'),
        const Divider(),
        SpecRow('Petrol/diesel cost / month', fmtMoney(fuelMonth, country)),
        SpecRow('Petrol/diesel cost / year', fmtMoney(fuelMonth * 12, country)),
        const SizedBox(height: 12),
        _NumField('EV consumption', _kwh, suffix: 'kWh / 100 km'),
        _NumField('Electricity price', _elecPrice, suffix: 'per kWh'),
        SpecRow('EV cost / month', fmtMoney(evMonth, country)),
        SpecRow('EV cost / year', fmtMoney(evMonth * 12, country)),
        if (fuelMonth > 0 && evMonth > 0)
          SpecRow('EV saves / year', fmtMoney(fuelMonth * 12 - evMonth * 12, country)),
      ],
    );
  }
}

class TcoView extends StatefulWidget {
  final AppState state;
  const TcoView({super.key, required this.state});
  @override
  State<TcoView> createState() => _TcoViewState();
}

class _TcoViewState extends State<TcoView> {
  late final _price = TextEditingController(
      text: widget.state.isIndia ? '1100000' : '42000');
  late final _fuelYear = TextEditingController(
      text: widget.state.isIndia ? '75000' : '2600');
  late final _insYear = TextEditingController(
      text: widget.state.isIndia ? '35000' : '2200');
  late final _maintYear = TextEditingController(
      text: widget.state.isIndia ? '15000' : '900');

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: Listenable.merge([_price, _fuelYear, _insYear, _maintYear]),
      builder: (context, _) => _content(context),
    );
  }

  Widget _content(BuildContext context) {
    final country = widget.state.country;
    final price = _num(_price, 0);
    final yearly =
        _num(_fuelYear, 0) + _num(_insYear, 0) + _num(_maintYear, 0);
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _NumField('On-road price (one-time)', _price),
        _NumField('Fuel / energy cost', _fuelYear, suffix: 'per year'),
        _NumField('Insurance', _insYear, suffix: 'per year'),
        _NumField('Service & maintenance', _maintYear, suffix: 'per year'),
        const Divider(),
        SpecRow('Running cost / year', fmtMoney(yearly, country)),
        SpecRow('Total cost — 3 years', fmtMoney(price + yearly * 3, country)),
        SpecRow('Total cost — 5 years', fmtMoney(price + yearly * 5, country)),
        const Text(
          'Purchase price plus your yearly running-cost estimates. '
          'Excludes resale value, loan interest and repairs — adjust the '
          'inputs to match your quotes.',
          style: TextStyle(fontSize: 11, color: Colors.white38),
        ),
      ],
    );
  }
}
