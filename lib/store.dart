// App state: country selection, favourites, compare tray, recently viewed,
// search history, saved filter presets and price watches. Everything is kept
// on-device with SharedPreferences — guest browsing needs no account.

import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class CompareEntry {
  final String modelId;
  final String variantName;
  const CompareEntry(this.modelId, this.variantName);
  Map<String, dynamic> toJson() => {'m': modelId, 'v': variantName};
  factory CompareEntry.fromJson(Map<String, dynamic> j) =>
      CompareEntry(j['m'] as String, j['v'] as String);
  @override
  bool operator ==(Object other) =>
      other is CompareEntry &&
      other.modelId == modelId &&
      other.variantName == variantName;
  @override
  int get hashCode => Object.hash(modelId, variantName);
}

class AppState extends ChangeNotifier {
  SharedPreferences? _prefs;

  String country = 'IN'; // brief: India is the default on first launch
  final Set<String> favourites = {}; // model ids (country-prefixed)
  final List<CompareEntry> compare = []; // max 4, same country only
  final List<String> recent = []; // model ids, most recent first
  final List<String> searchHistory = [];
  final Map<String, Map<String, dynamic>> savedFilters = {}; // name -> preset
  final Set<String> priceWatches = {}; // model ids
  String canadaProvince = 'Ontario (HST 13%)';
  String? backendUrl; // optional FastAPI base URL; null => bundled data only

  bool get isIndia => country == 'IN';
  String get currency => isIndia ? 'INR' : 'CAD';

  Future<void> init() async {
    _prefs = await SharedPreferences.getInstance();
    final p = _prefs!;
    country = p.getString('country') ?? 'IN';
    favourites.addAll(p.getStringList('favourites') ?? []);
    recent.addAll(p.getStringList('recent') ?? []);
    searchHistory.addAll(p.getStringList('searchHistory') ?? []);
    priceWatches.addAll(p.getStringList('priceWatches') ?? []);
    canadaProvince =
        p.getString('canadaProvince') ?? 'Ontario (HST 13%)';
    backendUrl = p.getString('backendUrl');
    final cmp = p.getString('compare');
    if (cmp != null) {
      for (final e in (jsonDecode(cmp) as List)) {
        compare.add(CompareEntry.fromJson((e as Map).cast<String, dynamic>()));
      }
    }
    final sf = p.getString('savedFilters');
    if (sf != null) {
      (jsonDecode(sf) as Map).forEach((k, v) {
        savedFilters[k] = (v as Map).cast<String, dynamic>();
      });
    }
    notifyListeners();
  }

  Future<void> _save() async {
    final p = _prefs;
    if (p == null) return;
    await p.setString('country', country);
    await p.setStringList('favourites', favourites.toList());
    await p.setStringList('recent', recent);
    await p.setStringList('searchHistory', searchHistory);
    await p.setStringList('priceWatches', priceWatches.toList());
    await p.setString('canadaProvince', canadaProvince);
    if (backendUrl == null) {
      await p.remove('backendUrl');
    } else {
      await p.setString('backendUrl', backendUrl!);
    }
    await p.setString(
        'compare', jsonEncode(compare.map((e) => e.toJson()).toList()));
    await p.setString('savedFilters', jsonEncode(savedFilters));
  }

  void setCountry(String c) {
    if (c == country) return;
    country = c;
    compare.clear(); // never mix countries/currencies in one comparison
    _save();
    notifyListeners();
  }

  void toggleFavourite(String modelId) {
    favourites.contains(modelId)
        ? favourites.remove(modelId)
        : favourites.add(modelId);
    _save();
    notifyListeners();
  }

  bool isFavourite(String modelId) => favourites.contains(modelId);

  void toggleWatch(String modelId) {
    priceWatches.contains(modelId)
        ? priceWatches.remove(modelId)
        : priceWatches.add(modelId);
    _save();
    notifyListeners();
  }

  bool isWatching(String modelId) => priceWatches.contains(modelId);

  /// Returns false when the compare tray is full (4) or from another country.
  bool addToCompare(CompareEntry e) {
    if (compare.contains(e)) return true;
    if (compare.length >= 4) return false;
    if (!e.modelId.startsWith(country.toLowerCase())) return false;
    compare.add(e);
    _save();
    notifyListeners();
    return true;
  }

  void removeFromCompare(CompareEntry e) {
    compare.remove(e);
    _save();
    notifyListeners();
  }

  void clearCompare() {
    compare.clear();
    _save();
    notifyListeners();
  }

  void markViewed(String modelId) {
    recent.remove(modelId);
    recent.insert(0, modelId);
    if (recent.length > 12) recent.removeRange(12, recent.length);
    _save();
    notifyListeners();
  }

  void recordSearch(String q) {
    final t = q.trim();
    if (t.isEmpty) return;
    searchHistory.remove(t);
    searchHistory.insert(0, t);
    if (searchHistory.length > 10) {
      searchHistory.removeRange(10, searchHistory.length);
    }
    _save();
    notifyListeners();
  }

  void saveFilterPreset(String name, Map<String, dynamic> preset) {
    savedFilters[name] = preset;
    _save();
    notifyListeners();
  }

  void deleteFilterPreset(String name) {
    savedFilters.remove(name);
    _save();
    notifyListeners();
  }

  // ---- Server catalogue cache (used by the Refresh button) ----
  static const _cacheKeys = {'IN': 'catCache_IN', 'CA': 'catCache_CA'};

  String? cachedCatalogueJson(String country) =>
      _prefs?.getString(_cacheKeys[country]!);

  DateTime? get catalogueCachedAt {
    final ms = _prefs?.getInt('catCacheAt');
    return ms == null ? null : DateTime.fromMillisecondsSinceEpoch(ms);
  }

  Future<void> saveCatalogueCache(String country, String rawJson) async {
    final p = _prefs;
    if (p == null) return;
    await p.setString(_cacheKeys[country]!, rawJson);
    await p.setInt('catCacheAt', DateTime.now().millisecondsSinceEpoch);
  }

  void setBackendUrl(String? url) {
    backendUrl = (url == null || url.trim().isEmpty) ? null : url.trim();
    _save();
    notifyListeners();
  }

  void setProvince(String p) {
    canadaProvince = p;
    _save();
    notifyListeners();
  }
}
