// Profile tab: guest info, favourites, price watches, recently viewed,
// saved filters, settings (province, optional backend) and About.

import 'package:flutter/material.dart';
import 'data.dart';
import 'store.dart';
import 'widgets.dart';
import 'screens_detail.dart' show openCarDetail;

class MoreScreen extends StatefulWidget {
  final AppState state;
  final Catalogue catalogue;
  const MoreScreen({super.key, required this.state, required this.catalogue});
  @override
  State<MoreScreen> createState() => _MoreScreenState();
}

class _MoreScreenState extends State<MoreScreen> {
  late final _backendCtrl =
      TextEditingController(text: widget.state.backendUrl ?? '');

  AppState get state => widget.state;

  @override
  Widget build(BuildContext context) {
    final cars = widget.catalogue.models(state.country);
    CarModel? find(String id) => widget.catalogue.byId(state.country, id);
    final favs = [for (final id in state.favourites) find(id)].whereType<CarModel>().toList();
    final watches = [for (final id in state.priceWatches) find(id)].whereType<CarModel>().toList();
    final recents = [for (final id in state.recent) find(id)].whereType<CarModel>().toList();

    return Scaffold(
      appBar: AppBar(title: const Text('Profile & Settings')),
      body: ListView(
        children: [
          const ListTile(
            leading: Icon(Icons.person_outline),
            title: Text('Browsing as guest'),
            subtitle: Text(
                'No account needed. Favourites, comparisons and settings are '
                'saved on this device only.'),
          ),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.public),
            title: const Text('Country'),
            subtitle: Text(state.isIndia
                ? 'India — INR, ex-showroom + estimated on-road, km/l'
                : 'Canada — CAD, MSRP + freight/taxes, L/100 km'),
            trailing: SegmentedButton<String>(
              segments: const [
                ButtonSegment(value: 'IN', label: Text('India')),
                ButtonSegment(value: 'CA', label: Text('Canada')),
              ],
              selected: {state.country},
              onSelectionChanged: (s) => state.setCountry(s.first),
            ),
          ),
          if (!state.isIndia)
            ListTile(
              leading: const Icon(Icons.receipt_long),
              title: const Text('Province (for tax estimates)'),
              trailing: DropdownButton<String>(
                value: state.canadaProvince,
                items: [
                  for (final p in kCanadaTaxRates.keys)
                    DropdownMenuItem(value: p, child: Text(p)),
                ],
                onChanged: (v) => state.setProvince(v!),
              ),
            ),
          const SectionTitle('Favourites'),
          if (favs.isEmpty)
            const ListTile(title: Text('No favourites yet — tap the heart on any car.')),
          for (final c in favs) _carTile(c),
          const SectionTitle('Price watches'),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 16),
            child: Text(
              'Cars you are watching for price changes. Prices in this build '
              'are the verified figures shown; live change alerts arrive when '
              'the catalogue is served by the AviksPro backend.',
              style: TextStyle(fontSize: 12, color: Colors.white54),
            ),
          ),
          if (watches.isEmpty)
            const ListTile(title: Text('No price watches yet.')),
          for (final c in watches) _carTile(c),
          const SectionTitle('Recently viewed'),
          if (recents.isEmpty)
            const ListTile(title: Text('Cars you open will appear here.')),
          for (final c in recents) _carTile(c),
          const SectionTitle('Saved filter presets'),
          if (state.savedFilters.isEmpty)
            const ListTile(
                title: Text('None yet — save one from Explore → Filters.')),
          for (final name in state.savedFilters.keys)
            ListTile(
              leading: const Icon(Icons.filter_alt_outlined),
              title: Text(name),
              trailing: IconButton(
                icon: const Icon(Icons.delete_outline),
                onPressed: () => state.deleteFilterPreset(name),
              ),
            ),
          const SectionTitle('Catalogue data'),
          ListTile(
            leading: const Icon(Icons.dataset_outlined),
            title: Text(
                'India: ${widget.catalogue.models('IN').length} models • '
                'Canada: ${widget.catalogue.models('CA').length} models'),
            subtitle: Text(
                'Bundled verified data'
                '${cars.isNotEmpty ? ' • verified ${cars.first.priceVerifiedDate}' : ''}'
                '. Every price shows its source on the car page.'),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: TextField(
              controller: _backendCtrl,
              decoration: InputDecoration(
                labelText: 'Backend URL (optional)',
                hintText: 'https://your-server.example.com',
                helperText:
                    'Leave empty to use the bundled catalogue. When set, the '
                    'app loads live data from the AviksPro FastAPI backend and '
                    'falls back to bundled data if it is unreachable.',
                border: const OutlineInputBorder(),
                suffixIcon: IconButton(
                  icon: const Icon(Icons.save),
                  tooltip: 'Save backend URL',
                  onPressed: () {
                    state.setBackendUrl(_backendCtrl.text);
                    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                        content: Text(
                            'Saved. Restart the app to load live data.')));
                  },
                ),
              ),
            ),
          ),
          const SectionTitle('About'),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const LogoBadge(height: 34),
                const SizedBox(height: 10),
                const Text('AviksPro Car Explorer v1.0.0'),
                const SizedBox(height: 6),
                const Text(
                  'New-car research for India and Canada. Prices and specs are '
                  'taken from official manufacturer sources and reputable '
                  'automotive publications, each labelled with its source and '
                  'verification date. Anything that could not be verified is '
                  'shown as "Not specified" — never estimated or invented. '
                  'On-road prices are estimates: Indian road tax and insurance '
                  'vary by state and insurer; Canadian totals vary by province '
                  'and dealer fees.',
                  style: TextStyle(fontSize: 12, color: Colors.white60),
                ),
                const SizedBox(height: 20),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _carTile(CarModel c) {
    return ListTile(
      leading: Icon(c.isElectric ? Icons.electric_car : Icons.directions_car),
      title: Text('${c.fullName} (${c.year})'),
      subtitle: Text(
          '${fmtMoney(c.minPrice, c.country)} ${c.country == 'IN' ? 'ex-showroom' : 'MSRP'} • verified ${c.priceVerifiedDate}'),
      trailing: const Icon(Icons.chevron_right),
      onTap: () => openCarDetail(context, state, c),
    );
  }
}
