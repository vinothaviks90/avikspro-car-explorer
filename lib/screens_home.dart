// Home: brand header, country switch, search, maker chips and curated
// sections (popular, latest, EV, hybrid, family SUVs, recently viewed).

import 'package:flutter/material.dart';
import 'data.dart';
import 'store.dart';
import 'widgets.dart';

typedef OpenCar = void Function(CarModel car);

class HomeScreen extends StatelessWidget {
  final AppState state;
  final List<CarModel> cars;
  final OpenCar onOpen;
  final VoidCallback onSeeAll;
  final Future<String> Function()? onRefresh;
  final bool refreshing;
  const HomeScreen({
    super.key,
    required this.state,
    required this.cars,
    required this.onOpen,
    required this.onSeeAll,
    this.onRefresh,
    this.refreshing = false,
  });

  @override
  Widget build(BuildContext context) {
    final makers = <String>{for (final c in cars) c.manufacturer}.toList()
      ..sort();
    final byPrice = [...cars]
      ..sort((a, b) => (a.minPrice ?? 0).compareTo(b.minPrice ?? 0));
    final latest = [...cars]..sort((a, b) => b.year.compareTo(a.year));
    final evs = cars.where((c) => c.isElectric).toList();
    final hybrids = cars.where((c) => c.isHybrid).toList();
    final family = cars
        .where((c) =>
            (c.bodyType == 'SUV' || c.bodyType == 'MUV') && c.seating >= 5)
        .toList();
    final recentCars = <CarModel>[
      for (final id in state.recent)
        ...cars.where((c) => c.id == id),
    ];
    final newlyAdded = cars.where((c) => c.isNewlyAdded).toList();

    return Scaffold(
      appBar: AppBar(
        title: const LogoBadge(height: 26),
        actions: [
          if (onRefresh != null)
            IconButton(
              tooltip: 'Refresh cars',
              icon: refreshing
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                          strokeWidth: 2, color: kGold),
                    )
                  : const Icon(Icons.refresh),
              onPressed: refreshing
                  ? null
                  : () async {
                      final msg = await onRefresh!();
                      if (context.mounted) {
                        ScaffoldMessenger.of(context)
                            .showSnackBar(SnackBar(content: Text(msg)));
                      }
                    },
            ),
          _countrySwitch(context),
          const SizedBox(width: 8),
        ],
      ),
      body: ListView(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
            child: Text(
              state.isIndia
                  ? 'New cars in India — verified ex-showroom prices'
                  : 'New cars in Canada — verified MSRP prices',
              style: const TextStyle(color: Colors.white70, fontSize: 13),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: SearchBar(
              hintText: 'Search cars, brands, variants…',
              leading: const Icon(Icons.search),
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) =>
                      CarSearchScreen(state: state, cars: cars, onOpen: onOpen),
                ),
              ),
            ),
          ),
          const SectionTitle('Popular manufacturers'),
          SizedBox(
            height: 42,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: makers.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (_, i) => ActionChip(
                label: Text(makers[i]),
                onPressed: onSeeAll,
              ),
            ),
          ),
          if (newlyAdded.isNotEmpty)
            _section('Recently added', newlyAdded),
          _section('Popular cars', byPrice.take(8).toList()),
          _section('Latest models', latest.take(8).toList()),
          if (evs.isNotEmpty) _section('Electric cars', evs),
          if (hybrids.isNotEmpty) _section('Hybrid cars', hybrids),
          if (family.isNotEmpty) _section('Family SUVs', family.take(8).toList()),
          if (recentCars.isNotEmpty)
            _section('Recently viewed', recentCars),
          const SizedBox(height: 12),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Text(
              'Prices verified ${cars.isEmpty ? '' : cars.first.priceVerifiedDate} • '
              'Source listed on every car page. Unverified details are shown as '
              '"Not specified" — never guessed.',
              style: const TextStyle(fontSize: 11, color: Colors.white38),
            ),
          ),
          const SizedBox(height: 20),
        ],
      ),
    );
  }

  Widget _countrySwitch(BuildContext context) {
    return SegmentedButton<String>(
      segments: const [
        ButtonSegment(value: 'IN', label: Text('India')),
        ButtonSegment(value: 'CA', label: Text('Canada')),
      ],
      selected: {state.country},
      onSelectionChanged: (s) => state.setCountry(s.first),
      style: const ButtonStyle(
        visualDensity: VisualDensity.compact,
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      ),
    );
  }

  Widget _section(String title, List<CarModel> list) {
    if (list.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionTitle(title),
        SizedBox(
          height: 252,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: list.length,
            separatorBuilder: (_, __) => const SizedBox(width: 10),
            itemBuilder: (_, i) => SizedBox(
              width: 218,
              child: CarCard(car: list[i], state: state, onTap: () => onOpen(list[i])),
            ),
          ),
        ),
      ],
    );
  }
}

class CarSearchScreen extends StatefulWidget {
  final AppState state;
  final List<CarModel> cars;
  final OpenCar onOpen;
  const CarSearchScreen(
      {super.key, required this.state, required this.cars, required this.onOpen});
  @override
  State<CarSearchScreen> createState() => _CarSearchScreenState();
}

class _CarSearchScreenState extends State<CarSearchScreen> {
  String _q = '';

  @override
  Widget build(BuildContext context) {
    final q = _q.toLowerCase();
    final results = q.isEmpty
        ? <CarModel>[]
        : widget.cars.where((c) {
            final hay =
                '${c.fullName} ${c.bodyType} ${c.fuelTypes.join(' ')} '
                        '${c.variants.map((v) => v.name).join(' ')}'
                    .toLowerCase();
            return q.split(' ').every((w) => hay.contains(w));
          }).toList();
    return Scaffold(
      appBar: AppBar(
        title: TextField(
          autofocus: true,
          decoration: const InputDecoration(
            hintText: 'Search cars, brands, variants…',
            border: InputBorder.none,
          ),
          onChanged: (v) => setState(() => _q = v),
          onSubmitted: (v) => widget.state.recordSearch(v),
        ),
      ),
      body: _q.isEmpty
          ? _history()
          : results.isEmpty
              ? const Center(child: Text('No cars match that search.'))
              : GridView.builder(
                  padding: const EdgeInsets.all(12),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    childAspectRatio: 0.72,
                    crossAxisSpacing: 10,
                    mainAxisSpacing: 10,
                  ),
                  itemCount: results.length,
                  itemBuilder: (_, i) => CarCard(
                    car: results[i],
                    state: widget.state,
                    onTap: () {
                      widget.state.recordSearch(_q);
                      widget.onOpen(results[i]);
                    },
                  ),
                ),
    );
  }

  Widget _history() {
    final h = widget.state.searchHistory;
    if (h.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text('Try "SUV", "hybrid", "Creta", "automatic under"… '
              'search matches names, body types, fuels and variant names.'),
        ),
      );
    }
    return ListView(
      children: [
        const SectionTitle('Recent searches'),
        for (final term in h)
          ListTile(
            leading: const Icon(Icons.history),
            title: Text(term),
            onTap: () => setState(() => _q = term),
          ),
      ],
    );
  }
}
