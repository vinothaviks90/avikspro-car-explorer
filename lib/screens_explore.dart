// Explore: full catalogue with advanced multi-criteria filters, sorting,
// live match counts and savable filter presets.

import 'package:flutter/material.dart';
import 'data.dart';
import 'store.dart';
import 'widgets.dart';
import 'screens_home.dart' show OpenCar;

class CarFilter {
  String query = '';
  Set<String> makers = {};
  Set<String> bodyTypes = {};
  Set<String> fuels = {};
  Set<String> transmissions = {};
  double? priceMin;
  double? priceMax;
  int minSeats = 4;
  double? minEconomyKmL; // unified economy floor (km/l equivalent)
  double? minSafetyStars; // parsed from "… 5 Star" ratings
  bool electricOnly = false;
  bool includeDiscontinued = false;
  String sort = 'priceAsc';

  Map<String, dynamic> toJson() => {
        'query': query,
        'makers': makers.toList(),
        'bodyTypes': bodyTypes.toList(),
        'fuels': fuels.toList(),
        'transmissions': transmissions.toList(),
        'priceMin': priceMin,
        'priceMax': priceMax,
        'minSeats': minSeats,
        'minEconomyKmL': minEconomyKmL,
        'minSafetyStars': minSafetyStars,
        'electricOnly': electricOnly,
        'includeDiscontinued': includeDiscontinued,
        'sort': sort,
      };

  static CarFilter fromJson(Map<String, dynamic> j) {
    final f = CarFilter();
    f.query = (j['query'] as String?) ?? '';
    f.makers = ((j['makers'] as List?) ?? []).map((e) => '$e').toSet();
    f.bodyTypes = ((j['bodyTypes'] as List?) ?? []).map((e) => '$e').toSet();
    f.fuels = ((j['fuels'] as List?) ?? []).map((e) => '$e').toSet();
    f.transmissions =
        ((j['transmissions'] as List?) ?? []).map((e) => '$e').toSet();
    f.priceMin = (j['priceMin'] as num?)?.toDouble();
    f.priceMax = (j['priceMax'] as num?)?.toDouble();
    f.minSeats = (j['minSeats'] as num?)?.toInt() ?? 4;
    f.minEconomyKmL = (j['minEconomyKmL'] as num?)?.toDouble();
    f.minSafetyStars = (j['minSafetyStars'] as num?)?.toDouble();
    f.electricOnly = j['electricOnly'] == true;
    f.includeDiscontinued = j['includeDiscontinued'] == true;
    f.sort = (j['sort'] as String?) ?? 'priceAsc';
    return f;
  }

  CarFilter clone() => CarFilter.fromJson(toJson());

  bool get isActive =>
      query.isNotEmpty ||
      makers.isNotEmpty ||
      bodyTypes.isNotEmpty ||
      fuels.isNotEmpty ||
      transmissions.isNotEmpty ||
      priceMin != null ||
      priceMax != null ||
      minSeats > 4 ||
      minEconomyKmL != null ||
      minSafetyStars != null ||
      electricOnly ||
      includeDiscontinued;
}

double? safetyStars(String? rating) {
  if (rating == null) return null;
  final m = RegExp(r'(\d+(?:\.\d+)?)\s*Star', caseSensitive: false)
      .firstMatch(rating);
  return m == null ? null : double.tryParse(m.group(1)!);
}

List<CarModel> applyFilter(List<CarModel> cars, CarFilter f) {
  final q = f.query.toLowerCase();
  final out = cars.where((c) {
    if (!f.includeDiscontinued && c.isDiscontinued) return false;
    if (q.isNotEmpty) {
      final hay = '${c.fullName} ${c.bodyType} ${c.fuelTypes.join(' ')} '
              '${c.variants.map((v) => v.name).join(' ')}'
          .toLowerCase();
      if (!q.split(' ').every((w) => hay.contains(w))) return false;
    }
    if (f.makers.isNotEmpty && !f.makers.contains(c.manufacturer)) {
      return false;
    }
    if (f.bodyTypes.isNotEmpty && !f.bodyTypes.contains(c.bodyType)) {
      return false;
    }
    if (f.fuels.isNotEmpty &&
        !c.fuelTypes.any((x) => f.fuels.contains(x))) {
      return false;
    }
    if (f.transmissions.isNotEmpty &&
        !c.transmissions.any((x) => f.transmissions.contains(x))) {
      return false;
    }
    if (f.electricOnly && !c.isElectric) return false;
    if (c.minPrice != null) {
      if (f.priceMin != null && c.minPrice! < f.priceMin!) return false;
      if (f.priceMax != null && c.minPrice! > f.priceMax!) return false;
    }
    if (c.seating < f.minSeats) return false;
    if (f.minEconomyKmL != null) {
      final e = c.bestEconomyKmL;
      if (e == null || e < f.minEconomyKmL!) return false;
    }
    if (f.minSafetyStars != null) {
      final s = safetyStars(c.safetyRating);
      if (s == null || s < f.minSafetyStars!) return false;
    }
    return true;
  }).toList();

  switch (f.sort) {
    case 'priceDesc':
      out.sort((a, b) => (b.minPrice ?? 0).compareTo(a.minPrice ?? 0));
      break;
    case 'economy':
      out.sort((a, b) =>
          (b.bestEconomyKmL ?? 0).compareTo(a.bestEconomyKmL ?? 0));
      break;
    case 'year':
      out.sort((a, b) => b.year.compareTo(a.year));
      break;
    case 'name':
      out.sort((a, b) => a.fullName.compareTo(b.fullName));
      break;
    default:
      out.sort((a, b) => (a.minPrice ?? 0).compareTo(b.minPrice ?? 0));
  }
  return out;
}

class ExploreScreen extends StatefulWidget {
  final AppState state;
  final List<CarModel> cars;
  final OpenCar onOpen;
  const ExploreScreen(
      {super.key, required this.state, required this.cars, required this.onOpen});
  @override
  State<ExploreScreen> createState() => _ExploreScreenState();
}

class _ExploreScreenState extends State<ExploreScreen> {
  CarFilter _f = CarFilter();
  String _loadedCountry = '';

  @override
  Widget build(BuildContext context) {
    // Country changed under us (Home switch) — reset filters.
    if (_loadedCountry != widget.state.country) {
      _loadedCountry = widget.state.country;
      _f = CarFilter();
    }
    final results = applyFilter(widget.cars, _f);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Explore Cars'),
        actions: [
          IconButton(
            icon: const Icon(Icons.tune),
            tooltip: 'Filters',
            onPressed: _openFilters,
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
            child: TextField(
              decoration: InputDecoration(
                hintText: 'Search within ${widget.state.isIndia ? 'India' : 'Canada'}…',
                prefixIcon: const Icon(Icons.search),
                border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12)),
                isDense: true,
              ),
              onChanged: (v) => setState(() => _f.query = v),
              onSubmitted: (v) => widget.state.recordSearch(v),
            ),
          ),
          if (widget.state.savedFilters.isNotEmpty)
            SizedBox(
              height: 40,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                children: [
                  for (final name in widget.state.savedFilters.keys)
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: InputChip(
                        label: Text(name),
                        onPressed: () => setState(() => _f = CarFilter.fromJson(
                            widget.state.savedFilters[name]!)),
                        onDeleted: () =>
                            widget.state.deleteFilterPreset(name),
                      ),
                    ),
                ],
              ),
            ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            child: Row(
              children: [
                Text('${results.length} matching cars',
                    style: const TextStyle(fontWeight: FontWeight.w600)),
                const Spacer(),
                DropdownButton<String>(
                  value: _f.sort,
                  underline: const SizedBox.shrink(),
                  items: const [
                    DropdownMenuItem(
                        value: 'priceAsc', child: Text('Price: low → high')),
                    DropdownMenuItem(
                        value: 'priceDesc', child: Text('Price: high → low')),
                    DropdownMenuItem(
                        value: 'economy', child: Text('Best economy')),
                    DropdownMenuItem(value: 'year', child: Text('Newest year')),
                    DropdownMenuItem(value: 'name', child: Text('Name A–Z')),
                  ],
                  onChanged: (v) => setState(() => _f.sort = v ?? 'priceAsc'),
                ),
              ],
            ),
          ),
          if (_f.isActive)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Row(
                children: [
                  TextButton.icon(
                    onPressed: () => setState(() => _f = CarFilter()),
                    icon: const Icon(Icons.clear_all, size: 18),
                    label: const Text('Clear all filters'),
                  ),
                ],
              ),
            ),
          Expanded(
            child: results.isEmpty
                ? const Center(
                    child: Text('No cars match. Try clearing a filter.'))
                : GridView.builder(
                    padding: const EdgeInsets.all(12),
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      childAspectRatio: 0.72,
                      crossAxisSpacing: 10,
                      mainAxisSpacing: 10,
                    ),
                    itemCount: results.length,
                    itemBuilder: (_, i) => CarCard(
                      car: results[i],
                      state: widget.state,
                      onTap: () => widget.onOpen(results[i]),
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  Future<void> _openFilters() async {
    final updated = await Navigator.push<CarFilter>(
      context,
      MaterialPageRoute(
        builder: (_) => FilterScreen(
          cars: widget.cars,
          state: widget.state,
          initial: _f.clone(),
        ),
      ),
    );
    if (updated != null) setState(() => _f = updated);
  }
}

class FilterScreen extends StatefulWidget {
  final List<CarModel> cars;
  final AppState state;
  final CarFilter initial;
  const FilterScreen(
      {super.key, required this.cars, required this.state, required this.initial});
  @override
  State<FilterScreen> createState() => _FilterScreenState();
}

class _FilterScreenState extends State<FilterScreen> {
  late CarFilter f;

  @override
  void initState() {
    super.initState();
    f = widget.initial;
  }

  @override
  Widget build(BuildContext context) {
    final cars = widget.cars;
    final makers = <String>{for (final c in cars) c.manufacturer}.toList()
      ..sort();
    final bodies = <String>{for (final c in cars) c.bodyType}.toList()..sort();
    final fuels = <String>{for (final c in cars) ...c.fuelTypes}.toList()
      ..sort();
    final trans = <String>{for (final c in cars) ...c.transmissions}.toList()
      ..sort();
    final prices = cars.map((c) => c.minPrice ?? 0).toList();
    final lo = prices.isEmpty ? 0.0 : prices.reduce((a, b) => a < b ? a : b);
    // Owner-set price caps: Canada up to $150,000, India up to ₹30,00,000.
    final hi = widget.state.country == 'CA' ? 150000.0 : 3000000.0;
    final count = applyFilter(cars, f).length;
    final country = widget.state.country;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Filters'),
        actions: [
          TextButton(
            onPressed: () => setState(() => f = CarFilter()),
            child: const Text('Reset'),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              OutlinedButton(
                onPressed: _savePreset,
                child: const Text('Save preset'),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: FilledButton(
                  onPressed: () => Navigator.pop(context, f),
                  child: Text('Show $count cars'),
                ),
              ),
            ],
          ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _multiChips('Manufacturer', makers, f.makers),
          _multiChips('Body type', bodies, f.bodyTypes),
          _multiChips('Fuel', fuels, f.fuels),
          _multiChips('Transmission', trans, f.transmissions),
          const SizedBox(height: 8),
          Text('Price (starting, ${country == 'IN' ? 'ex-showroom' : 'MSRP'})',
              style: const TextStyle(fontWeight: FontWeight.bold)),
          RangeSlider(
            values: RangeValues(f.priceMin ?? lo, f.priceMax ?? hi),
            min: lo,
            max: hi <= lo ? lo + 1 : hi,
            divisions: 40,
            labels: RangeLabels(
              fmtMoney(f.priceMin ?? lo, country),
              fmtMoney(f.priceMax ?? hi, country),
            ),
            onChanged: (v) => setState(() {
              f.priceMin = v.start <= lo ? null : v.start;
              f.priceMax = v.end >= hi ? hi : v.end;
            }),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(fmtMoney(f.priceMin ?? lo, country)),
              Text(fmtMoney(f.priceMax ?? hi, country)),
            ],
          ),
          const SizedBox(height: 14),
          Text('Minimum seats: ${f.minSeats}',
              style: const TextStyle(fontWeight: FontWeight.bold)),
          Slider(
            value: f.minSeats.toDouble(),
            min: 4,
            max: 8,
            divisions: 4,
            label: '${f.minSeats}',
            onChanged: (v) => setState(() => f.minSeats = v.round()),
          ),
          Text(
              'Minimum fuel economy: '
              '${f.minEconomyKmL == null ? 'Any' : '${fmtNum(f.minEconomyKmL)} km/l'}',
              style: const TextStyle(fontWeight: FontWeight.bold)),
          Slider(
            value: f.minEconomyKmL ?? 8,
            min: 8,
            max: 26,
            divisions: 18,
            onChanged: (v) => setState(
                () => f.minEconomyKmL = v <= 8.1 ? null : v),
          ),
          Text(
              'Minimum safety rating: '
              '${f.minSafetyStars == null ? 'Any' : '${fmtNum(f.minSafetyStars, digits: 0)} stars'}',
              style: const TextStyle(fontWeight: FontWeight.bold)),
          Slider(
            value: f.minSafetyStars ?? 0,
            min: 0,
            max: 5,
            divisions: 5,
            onChanged: (v) =>
                setState(() => f.minSafetyStars = v == 0 ? null : v),
          ),
          SwitchListTile(
            title: const Text('Electric only'),
            value: f.electricOnly,
            onChanged: (v) => setState(() => f.electricOnly = v),
          ),
          SwitchListTile(
            title: const Text('Include discontinued models'),
            value: f.includeDiscontinued,
            onChanged: (v) => setState(() => f.includeDiscontinued = v),
          ),
          const SizedBox(height: 8),
          Text('$count cars match these filters',
              style: const TextStyle(color: kGoldSoft)),
        ],
      ),
    );
  }

  Widget _multiChips(String title, List<String> options, Set<String> selected) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
        const SizedBox(height: 6),
        Wrap(
          spacing: 8,
          runSpacing: 4,
          children: [
            for (final o in options)
              FilterChip(
                label: Text(o),
                selected: selected.contains(o),
                onSelected: (on) => setState(
                    () => on ? selected.add(o) : selected.remove(o)),
              ),
          ],
        ),
        const SizedBox(height: 12),
      ],
    );
  }

  Future<void> _savePreset() async {
    final ctrl = TextEditingController();
    final name = await showDialog<String>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Save filter preset'),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          decoration: const InputDecoration(hintText: 'e.g. Family SUV under budget'),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel')),
          FilledButton(
              onPressed: () => Navigator.pop(context, ctrl.text.trim()),
              child: const Text('Save')),
        ],
      ),
    );
    if (name != null && name.isNotEmpty) {
      widget.state.saveFilterPreset(name, f.toJson());
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Preset "$name" saved')));
      }
    }
  }
}
