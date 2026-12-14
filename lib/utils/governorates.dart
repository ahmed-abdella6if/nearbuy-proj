import 'dart:math';

/// One Egyptian governorate: the English name saved on orders (the same name
/// supermarkets use), its Arabic name, the capital's coordinates, and words
/// that phone geocoders use for it.
class Governorate {
  final String name;
  final String arabic;
  final double lat;
  final double lng;
  final List<String> match;
  const Governorate(this.name, this.arabic, this.lat, this.lng, this.match);
}

const governorates = <Governorate>[
  Governorate('Gharbia', 'الغربية', 30.7865, 31.0004, ['gharb', 'غربي']),
  Governorate('Cairo', 'القاهرة', 30.0444, 31.2357, ['cairo', 'qahir', 'قاهر']),
  Governorate('Giza', 'الجيزة', 30.0131, 31.2089, ['giza', 'gizeh', 'جيز']),
  Governorate('Alexandria', 'الإسكندرية', 31.2001, 29.9187, ['alex', 'سكندري']),
  Governorate('Qalyubia', 'القليوبية', 30.4660, 31.1858, ['qaly', 'qalu', 'kalyo', 'قليوبي']),
  Governorate('Monufia', 'المنوفية', 30.5524, 31.0106, ['monuf', 'menouf', 'minuf', 'منوفي']),
  Governorate('Dakahlia', 'الدقهلية', 31.0409, 31.3785, ['dakah', 'daqah', 'دقهلي']),
  Governorate('Sharqia', 'الشرقية', 30.5877, 31.5020, ['sharq', 'sharkia', 'شرقي']),
  Governorate('Kafr El Sheikh', 'كفر الشيخ', 31.1107, 30.9388, ['kafr', 'كفر الشيخ']),
  Governorate('Beheira', 'البحيرة', 31.0341, 30.4682, ['behei', 'buhay', 'beheir', 'بحير']),
  Governorate('Damietta', 'دمياط', 31.4165, 31.8133, ['damiet', 'dumyat', 'دمياط']),
  Governorate('Port Said', 'بورسعيد', 31.2653, 32.3019, ['port said', 'بورسعيد', 'بور سعيد']),
  Governorate('Ismailia', 'الإسماعيلية', 30.5965, 32.2715, ['ismail', 'سماعيلي']),
  Governorate('Suez', 'السويس', 29.9668, 32.5498, ['suez', 'سويس']),
  Governorate('Faiyum', 'الفيوم', 29.3084, 30.8428, ['faiy', 'fayo', 'فيوم']),
  Governorate('Beni Suef', 'بني سويف', 29.0661, 31.0994, ['beni suef', 'bani suwayf', 'بني سويف']),
  Governorate('Minya', 'المنيا', 28.0871, 30.7618, ['minya', 'minia', 'منيا']),
  Governorate('Asyut', 'أسيوط', 27.1783, 31.1859, ['asyut', 'assiut', 'سيوط']),
  Governorate('Sohag', 'سوهاج', 26.5591, 31.6957, ['sohag', 'suhaj', 'سوهاج']),
  Governorate('Qena', 'قنا', 26.1551, 32.7160, ['qena', 'qina', 'قنا']),
  Governorate('Luxor', 'الأقصر', 25.6872, 32.6396, ['luxor', 'aqsur', 'أقصر', 'اقصر']),
  Governorate('Aswan', 'أسوان', 24.0889, 32.8998, ['aswan', 'سوان']),
  Governorate('Red Sea', 'البحر الأحمر', 27.2579, 33.8116, ['red sea', 'بحر الأحمر', 'بحر الاحمر']),
  Governorate('New Valley', 'الوادي الجديد', 25.4390, 30.5586, ['new valley', 'wadi al jadid', 'وادي الجديد']),
  Governorate('Matrouh', 'مطروح', 31.3543, 27.2373, ['matr', 'مطروح']),
  Governorate('North Sinai', 'شمال سيناء', 31.1316, 33.7984, ['north sinai', 'شمال سيناء']),
  Governorate('South Sinai', 'جنوب سيناء', 28.2394, 33.6227, ['south sinai', 'جنوب سيناء']),
];

/// The governorate a geocoder's text refers to, or null when it is not clear.
Governorate? findGovernorate(String? text) {
  final t = (text ?? '').toLowerCase();
  if (t.trim().isEmpty) return null;
  for (final g in governorates) {
    if (g.name.toLowerCase() == t || g.match.any(t.contains)) return g;
  }
  return null;
}

Governorate? governorateByName(String? name) {
  for (final g in governorates) {
    if (g.name == name) return g;
  }
  return null;
}

/// Distance in kilometres between two points on Earth.
double distanceKm(double lat1, double lng1, double lat2, double lng2) {
  const r = 6371.0;
  double rad(double d) => d * pi / 180;
  final dLat = rad(lat2 - lat1), dLng = rad(lng2 - lng1);
  final a = sin(dLat / 2) * sin(dLat / 2) + cos(rad(lat1)) * cos(rad(lat2)) * sin(dLng / 2) * sin(dLng / 2);
  return 2 * r * asin(sqrt(a));
}
