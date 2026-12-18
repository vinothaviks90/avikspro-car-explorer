// Smoke tests for AviksPro Car Explorer: data parsing + breakup math.
import 'package:flutter_test/flutter_test.dart';
import 'package:avikspro_car_explorer/data.dart';

void main() {
  test('india on-road breakup adds tax, insurance, registration', () {
    final b = indiaOnRoad(1000000, roadTaxPct: 10, insurancePct: 5, registration: 6000);
    expect(b.roadTax, 100000);
    expect(b.insurance, 50000);
    expect(b.onRoad, 1156000);
  });

  test('canada on-road breakup applies provincial tax on msrp+freight+fees', () {
    final b = canadaOnRoad(30000, 2000, 13, fees: 100);
    expect(b.tax, closeTo(32100 * 0.13, 0.01));
    expect(b.onRoad, closeTo(32100 * 1.13, 0.01));
    expect(b.freightIsEstimate, isFalse);
    final est = canadaOnRoad(30000, null, 13);
    expect(est.freightIsEstimate, isTrue);
  });

  test('money formatting: indian grouping for INR, western for CAD', () {
    expect(fmtMoney(1234567, 'IN'), '₹12,34,567');
    expect(fmtMoney(1234567, 'CA'), '\$1,234,567');
    expect(fmtMoney(null, 'IN'), 'Not specified');
  });

  test('model parses from seed-shaped json; missing specs stay null', () {
    final m = CarModel.fromJson({
      'manufacturer': 'Test Motors',
      'model': 'Example',
      'year': 2026,
      'status': 'current',
      'bodyType': 'SUV',
      'seating': 5,
      'fuelTypes': ['Petrol'],
      'transmissions': ['Manual'],
      'driveTrain': null,
      'overview': 'x',
      'keySpecs': {'engine': '1.2L', 'mileageKmL': 20.0, 'safetyRating': null},
      'features': <String>[],
      'variants': [
        {'name': 'Base', 'price': 500000, 'priceType': 'ex_showroom'}
      ],
      'sourceName': 'Src',
      'sourceUrl': 'https://example.com',
      'priceVerifiedDate': '2026-11-08',
    }, 'IN');
    expect(m.minPrice, 500000);
    expect(m.safetyRating, isNull);
    expect(m.bestMileageKmL, 20.0);
    expect(m.id, startsWith('in_'));
  });
}
