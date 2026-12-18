// Shared UI pieces: brand header, car cards, placeholder visuals.
// Seed data carries no car photos (image licensing) — cards use a branded
// placeholder; when the backend supplies an imageUrl it is shown instead.

import 'package:flutter/material.dart';
import 'data.dart';
import 'store.dart';

const kNavy = Color(0xFF0A1428);
const kNavy2 = Color(0xFF12233F);
const kGold = Color(0xFFC9A227);
const kGoldSoft = Color(0xFFE7C65B);

class LogoBadge extends StatelessWidget {
  final double height;
  const LogoBadge({super.key, this.height = 30});
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Image.asset(
        'assets/images/avikspro-logo-black-on-white.jpg',
        height: height,
        fit: BoxFit.contain,
      ),
    );
  }
}

/// Car photo: bundled freely-licensed photo first, then a backend-supplied
/// URL, then the branded stand-in.
class CarVisual extends StatelessWidget {
  final CarModel car;
  final double height;
  const CarVisual({super.key, required this.car, this.height = 120});
  @override
  Widget build(BuildContext context) {
    Widget? photo;
    if (car.imageAsset != null && car.imageAsset!.isNotEmpty) {
      photo = Image.asset(
        'assets/images/${car.imageAsset}',
        height: height,
        width: double.infinity,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => _placeholder(),
      );
    } else if (car.imageUrl != null && car.imageUrl!.isNotEmpty) {
      photo = Image.network(
        car.imageUrl!,
        height: height,
        width: double.infinity,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => _placeholder(),
      );
    }
    if (photo == null) return _placeholder();
    return Stack(
      children: [
        photo,
        if (car.isDiscontinued)
          Positioned(
            right: 8,
            top: 8,
            child: _chip('DISCONTINUED', Colors.redAccent),
          ),
        if (car.isUpcoming)
          Positioned(
            right: 8,
            top: 8,
            child: _chip('UPCOMING', Colors.teal),
          ),
      ],
    );
  }

  Widget _placeholder() {
    final icon = car.isElectric
        ? Icons.electric_car
        : car.bodyType == 'Pickup Truck'
            ? Icons.local_shipping
            : car.bodyType == 'Hatchback'
                ? Icons.directions_car_filled
                : Icons.directions_car;
    return Container(
      height: height,
      width: double.infinity,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [kNavy2, kNavy],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Stack(
        children: [
          Center(
            child: Icon(icon, size: height * 0.52, color: kGoldSoft),
          ),
          Positioned(
            left: 10,
            bottom: 8,
            child: Text(
              car.fullName,
              style: const TextStyle(
                  color: Colors.white70,
                  fontSize: 12,
                  fontWeight: FontWeight.w600),
            ),
          ),
          if (car.isDiscontinued)
            Positioned(
              right: 8,
              top: 8,
              child: _chip('DISCONTINUED', Colors.redAccent),
            ),
          if (car.isUpcoming)
            Positioned(
              right: 8,
              top: 8,
              child: _chip('UPCOMING', Colors.teal),
            ),
        ],
      ),
    );
  }

  Widget _chip(String t, Color c) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
        decoration:
            BoxDecoration(color: c, borderRadius: BorderRadius.circular(4)),
        child: Text(t,
            style: const TextStyle(
                color: Colors.white,
                fontSize: 9,
                fontWeight: FontWeight.bold)),
      );
}

class CarCard extends StatelessWidget {
  final CarModel car;
  final AppState state;
  final VoidCallback onTap;
  const CarCard(
      {super.key, required this.car, required this.state, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final country = car.country;
    final economy = country == 'IN'
        ? (car.bestMileageKmL != null
            ? '${fmtNum(car.bestMileageKmL)} km/l'
            : null)
        : (car.fuelEconomyL100km != null
            ? '${fmtNum(car.fuelEconomyL100km)} L/100 km'
            : null);
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            CarVisual(car: car, height: 110),
            Padding(
              padding: const EdgeInsets.all(10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          '${car.fullName} (${car.year})',
                          style: const TextStyle(
                              fontWeight: FontWeight.bold, fontSize: 14),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      IconButton(
                        visualDensity: VisualDensity.compact,
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(),
                        icon: Icon(
                          state.isFavourite(car.id)
                              ? Icons.favorite
                              : Icons.favorite_border,
                          color: state.isFavourite(car.id)
                              ? Colors.redAccent
                              : null,
                          size: 20,
                        ),
                        onPressed: () => state.toggleFavourite(car.id),
                      ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${car.bodyType} • ${car.seating} seats • ${car.fuelTypes.join('/')}',
                    style:
                        const TextStyle(fontSize: 11, color: Colors.white60),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 6),
                  Text(
                    car.minPrice == null
                        ? 'Price not specified'
                        : '${fmtMoney(car.minPrice, country)}'
                            '${car.maxPrice != null && car.maxPrice != car.minPrice ? ' – ${fmtMoney(car.maxPrice, country)}' : ''}',
                    style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                        color: kGoldSoft),
                  ),
                  Text(
                    country == 'IN'
                        ? 'Ex-showroom • verified ${car.priceVerifiedDate}'
                        : 'Base MSRP • verified ${car.priceVerifiedDate}',
                    style:
                        const TextStyle(fontSize: 10, color: Colors.white38),
                  ),
                  if (economy != null || car.evRangeKm != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text(
                        [
                          if (economy != null) economy,
                          if (car.evRangeKm != null)
                            'Range ${fmtNum(car.evRangeKm, digits: 0)} km',
                          if (car.safetyRating != null) car.safetyRating!,
                        ].join(' • '),
                        style: const TextStyle(
                            fontSize: 11, color: Colors.white70),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class SpecRow extends StatelessWidget {
  final String label;
  final String value;
  const SpecRow(this.label, this.value, {super.key});
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 138,
            child: Text(label,
                style: const TextStyle(color: Colors.white54, fontSize: 13)),
          ),
          Expanded(
            child: Text(value,
                style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500)),
          ),
        ],
      ),
    );
  }
}

class SectionTitle extends StatelessWidget {
  final String text;
  const SectionTitle(this.text, {super.key});
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 18, 16, 8),
      child: Text(text,
          style: const TextStyle(
              fontSize: 16, fontWeight: FontWeight.bold, color: kGoldSoft)),
    );
  }
}

// ---- Exterior colour swatches (indicative tints for official colour names)

const _kTintKeywords = <String, Color>{
  'white': Color(0xFFEDEDEA),
  'black': Color(0xFF17181C),
  'grey': Color(0xFF7A7F85),
  'gray': Color(0xFF7A7F85),
  'silver': Color(0xFFC0C4C9),
  'red': Color(0xFFA31621),
  'crimson': Color(0xFFA31621),
  'scarlet': Color(0xFFB02318),
  'ruby': Color(0xFF8E1B30),
  'rouge': Color(0xFFA31621),
  'blue': Color(0xFF2456A6),
  'sapphire': Color(0xFF1D3F77),
  'azure': Color(0xFF2E6DA8),
  'teal': Color(0xFF1F7A72),
  'green': Color(0xFF2E6E4E),
  'emerald': Color(0xFF1E7A4F),
  'olive': Color(0xFF6B7040),
  'brown': Color(0xFF6E4520),
  'bronze': Color(0xFF8C6239),
  'copper': Color(0xFF9A5B33),
  'caramel': Color(0xFFB07B3F),
  'orange': Color(0xFFD96C1E),
  'yellow': Color(0xFFE3B505),
  'gold': Color(0xFFC9A227),
  'beige': Color(0xFFD8C49A),
  'sand': Color(0xFFD3BE93),
  'champagne': Color(0xFFD9C9A3),
  'purple': Color(0xFF5B3A8E),
  'violet': Color(0xFF5B3A8E),
};

/// Indicative tint for an official colour name: the earliest colour word in
/// the name wins, so "Pearl White with Black Roof" reads as white.
Color tintForColorName(String name) {
  final n = name.toLowerCase();
  var best = const Color(0xFF9AA0A6);
  var bestIdx = 1 << 30;
  _kTintKeywords.forEach((word, color) {
    final i = n.indexOf(word);
    if (i >= 0 && i < bestIdx) {
      bestIdx = i;
      best = color;
    }
  });
  return best;
}

/// Small round swatch for one colour name; dual-tone names (roof / dual tone)
/// get a split swatch with the roof colour on top.
class ColorSwatchDot extends StatelessWidget {
  final String colorName;
  const ColorSwatchDot({super.key, required this.colorName});

  @override
  Widget build(BuildContext context) {
    final n = colorName.toLowerCase();
    final body = tintForColorName(colorName);
    final dual = n.contains('roof') ||
        n.contains('dual tone') ||
        n.contains('dual-tone') ||
        n.contains('two-tone') ||
        n.contains('two tone');
    Color? roof;
    if (dual) {
      roof = n.contains('white roof') || n.contains('with white')
          ? const Color(0xFFEDEDEA)
          : const Color(0xFF17181C);
    }
    return Container(
      width: 22,
      height: 22,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white24),
        gradient: roof == null
            ? null
            : LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [roof, body],
                stops: const [0.42, 0.42],
              ),
        color: roof == null ? body : null,
      ),
    );
  }
}

/// One colour option: swatch + official name.
class ColorOptionChip extends StatelessWidget {
  final String colorName;
  const ColorOptionChip({super.key, required this.colorName});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: kNavy2,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          ColorSwatchDot(colorName: colorName),
          const SizedBox(width: 8),
          Text(colorName, style: const TextStyle(fontSize: 13)),
        ],
      ),
    );
  }
}
