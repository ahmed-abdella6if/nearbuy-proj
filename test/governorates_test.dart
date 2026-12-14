import 'package:aha/utils/governorates.dart';
import 'package:flutter_test/flutter_test.dart';

Governorate nearestCapital(double lat, double lng) {
  var best = governorates.first;
  var bestKm = double.infinity;
  for (final g in governorates) {
    final d = distanceKm(lat, lng, g.lat, g.lng);
    if (d < bestKm) {
      bestKm = d;
      best = g;
    }
  }
  return best;
}

void main() {
  test('geocoder names map to the governorate supermarkets use', () {
    expect(findGovernorate('Gharbia Governorate')?.name, 'Gharbia');
    expect(findGovernorate('Al Gharbiyah')?.name, 'Gharbia');
    expect(findGovernorate('محافظة الغربية')?.name, 'Gharbia');
    expect(findGovernorate('Cairo Governorate')?.name, 'Cairo');
    expect(findGovernorate('محافظة الإسكندرية')?.name, 'Alexandria');
    expect(findGovernorate('Kafr El Sheikh Governorate')?.name, 'Kafr El Sheikh');
    expect(findGovernorate('South Sinai Governorate')?.name, 'South Sinai');
    expect(findGovernorate(''), isNull);
    expect(findGovernorate('Somewhere else'), isNull);
  });

  test('distance between Tanta and Cairo is about 80 km', () {
    final d = distanceKm(30.7865, 31.0004, 30.0444, 31.2357);
    expect(d, closeTo(85, 10));
  });

  test('nearest capital fallback', () {
    expect(nearestCapital(30.79, 31.00).name, 'Gharbia'); // Tanta
    expect(nearestCapital(31.21, 29.95).name, 'Alexandria');
    expect(nearestCapital(24.09, 32.90).name, 'Aswan');
  });

  test('every governorate has a unique name', () {
    expect(governorates.map((g) => g.name).toSet().length, governorates.length);
    expect(governorates.length, 27);
  });
}
