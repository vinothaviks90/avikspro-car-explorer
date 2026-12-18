// AviksPro Car Explorer — entry point, theme, splash and root navigation.
// Data: bundled verified catalogue (assets/data) with an optional FastAPI
// backend override (Settings → Backend URL). Works fully offline.

import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'data.dart';
import 'store.dart';
import 'widgets.dart';
import 'screens_home.dart';
import 'screens_explore.dart';
import 'screens_detail.dart' show openCarDetail;
import 'screens_tools.dart';
import 'screens_more.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final state = AppState();
  await state.init();
  runApp(CarExplorerApp(state: state));
}

class CarExplorerApp extends StatelessWidget {
  final AppState state;
  const CarExplorerApp({super.key, required this.state});

  @override
  Widget build(BuildContext context) {
    final scheme = ColorScheme.fromSeed(
      seedColor: kNavy,
      brightness: Brightness.dark,
      primary: kGold,
      surface: kNavy2,
    );
    return MaterialApp(
      title: 'AviksPro Car Explorer',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        colorScheme: scheme,
        scaffoldBackgroundColor: kNavy,
        appBarTheme: const AppBarTheme(
          backgroundColor: kNavy,
          foregroundColor: Colors.white,
          elevation: 0,
        ),
        cardTheme: const CardThemeData(color: kNavy2),
        navigationBarTheme: const NavigationBarThemeData(
          backgroundColor: kNavy2,
          indicatorColor: kGold,
        ),
        chipTheme: const ChipThemeData(side: BorderSide(color: kGoldSoft)),
      ),
      home: RootShell(state: state),
    );
  }
}

class RootShell extends StatefulWidget {
  final AppState state;
  const RootShell({super.key, required this.state});
  @override
  State<RootShell> createState() => _RootShellState();
}

class _RootShellState extends State<RootShell> {
  Catalogue? _catalogue;
  bool _splashDone = false;
  bool _refreshing = false;
  int _tab = 0;

  AppState get state => widget.state;

  @override
  void initState() {
    super.initState();
    _load();
    Future.delayed(const Duration(milliseconds: 1400), () {
      if (mounted) setState(() => _splashDone = true);
    });
  }

  Future<void> _load() async {
    var cat = await Catalogue.loadBundled();
    cat = _applyCache(cat);
    final url = state.backendUrl;
    if (url != null && url.isNotEmpty) {
      final (updated, _) = await _tryBackend(cat, url);
      cat = updated;
    }
    if (mounted) setState(() => _catalogue = cat);
  }

  /// Overlay any server catalogue saved by an earlier Refresh.
  Catalogue _applyCache(Catalogue base) {
    final merged = Map<String, List<CarModel>>.from(base.byCountry);
    for (final c in ['IN', 'CA']) {
      final raw = state.cachedCatalogueJson(c);
      if (raw == null) continue;
      try {
        final parsed = Catalogue.fromApiJson(
            (jsonDecode(raw) as Map).cast<String, dynamic>());
        if ((parsed.byCountry[c] ?? []).isNotEmpty) {
          merged[c] = parsed.byCountry[c]!;
        }
      } catch (_) {
        // Corrupt cache entry — ignore it and keep the bundled data.
      }
    }
    return Catalogue(merged);
  }

  /// Optional live data: GET {url}/api/catalogue/{country}. Any failure keeps
  /// the current data — the app never blocks on the network. Successful
  /// responses are cached on-device so a Refresh survives restarts.
  /// Returns the (possibly updated) catalogue and whether the server answered.
  Future<(Catalogue, bool)> _tryBackend(Catalogue base, String baseUrl) async {
    var anyOk = false;
    try {
      final client = HttpClient()
        ..connectionTimeout = const Duration(seconds: 6);
      final merged = Map<String, List<CarModel>>.from(base.byCountry);
      for (final c in ['IN', 'CA']) {
        final req = await client
            .getUrl(Uri.parse('$baseUrl/api/catalogue/$c'))
            .timeout(const Duration(seconds: 6));
        final resp = await req.close().timeout(const Duration(seconds: 6));
        if (resp.statusCode == 200) {
          final body = await resp.transform(utf8.decoder).join();
          final parsed = Catalogue.fromApiJson(
              (jsonDecode(body) as Map).cast<String, dynamic>());
          if ((parsed.byCountry[c] ?? []).isNotEmpty) {
            merged[c] = parsed.byCountry[c]!;
            await state.saveCatalogueCache(c, body);
            anyOk = true;
          }
        }
      }
      client.close();
      return (Catalogue(merged), anyOk);
    } catch (_) {
      return (base, anyOk);
    }
  }

  /// Refresh button: fetch the newest catalogue from the server (when one is
  /// set in Profile) so recently added cars appear without an app update.
  /// With no server set, the built-in catalogue is already the latest.
  Future<String> _refresh() async {
    if (_refreshing) return 'Already refreshing…';
    setState(() => _refreshing = true);
    try {
      final bundled = await Catalogue.loadBundled();
      final url = state.backendUrl;
      if (url == null || url.isEmpty) {
        final withCache = _applyCache(bundled);
        if (mounted) setState(() => _catalogue = withCache);
        final total =
            withCache.byCountry.values.fold(0, (a, l) => a + l.length);
        return 'You have the latest built-in catalogue ($total cars). '
            'New cars arrive with app updates — or set a catalogue server '
            'in Profile to fetch live updates here.';
      }
      final base = _applyCache(bundled);
      final (updated, ok) = await _tryBackend(base, url);
      if (mounted) setState(() => _catalogue = updated);
      if (!ok) {
        return 'Could not reach the catalogue server. '
            'Showing the built-in catalogue.';
      }
      final total = updated.byCountry.values.fold(0, (a, l) => a + l.length);
      final newly = updated.byCountry.values
          .expand((l) => l)
          .where((c) => c.isNewlyAdded)
          .length;
      return 'Catalogue refreshed — $total cars'
          '${newly > 0 ? ', $newly recently added' : ''}.';
    } finally {
      if (mounted) setState(() => _refreshing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_splashDone || _catalogue == null) return _splash();
    final cat = _catalogue!;
    return AnimatedBuilder(
      animation: state,
      builder: (context, _) {
        final cars = cat.models(state.country);
        final pages = <Widget>[
          HomeScreen(
            state: state,
            cars: cars,
            onOpen: (car) => openCarDetail(context, state, car),
            onSeeAll: () => setState(() => _tab = 1),
            onRefresh: _refresh,
            refreshing: _refreshing,
          ),
          ExploreScreen(
            state: state,
            cars: cars,
            onOpen: (car) => openCarDetail(context, state, car),
          ),
          CompareScreen(state: state, catalogue: cat),
          ToolsScreen(state: state, cars: cars),
          MoreScreen(state: state, catalogue: cat),
        ];
        return Scaffold(
          body: IndexedStack(index: _tab, children: pages),
          bottomNavigationBar: NavigationBar(
            selectedIndex: _tab,
            onDestinationSelected: (i) => setState(() => _tab = i),
            destinations: [
              const NavigationDestination(
                  icon: Icon(Icons.home_outlined),
                  selectedIcon: Icon(Icons.home),
                  label: 'Home'),
              const NavigationDestination(
                  icon: Icon(Icons.explore_outlined),
                  selectedIcon: Icon(Icons.explore),
                  label: 'Explore'),
              NavigationDestination(
                icon: Badge(
                  isLabelVisible: state.compare.isNotEmpty,
                  label: Text('${state.compare.length}'),
                  child: const Icon(Icons.compare_arrows_outlined),
                ),
                selectedIcon: const Icon(Icons.compare_arrows),
                label: 'Compare',
              ),
              const NavigationDestination(
                  icon: Icon(Icons.calculate_outlined),
                  selectedIcon: Icon(Icons.calculate),
                  label: 'Calculators'),
              const NavigationDestination(
                  icon: Icon(Icons.person_outline),
                  selectedIcon: Icon(Icons.person),
                  label: 'Profile'),
            ],
          ),
        );
      },
    );
  }

  Widget _splash() {
    return Scaffold(
      backgroundColor: kNavy,
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Image.asset(
                'assets/images/avikspro-logo-black-on-white.jpg',
                width: 240,
                fit: BoxFit.contain,
              ),
            ),
            const SizedBox(height: 22),
            const Text('CAR EXPLORER',
                style: TextStyle(
                    color: kGoldSoft,
                    fontSize: 20,
                    letterSpacing: 4,
                    fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            const Text('India • Canada',
                style: TextStyle(color: Colors.white54)),
            const SizedBox(height: 26),
            const CircularProgressIndicator(color: kGold),
          ],
        ),
      ),
    );
  }
}
