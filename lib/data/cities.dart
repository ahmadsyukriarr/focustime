import 'dart:math';

class City {
  final String code;
  final String name;
  final double lat;
  final double lon;
  const City(this.code, this.name, this.lat, this.lon);
}

/// Where a user can live. Every flight leaves from here.
const homeCities = [
  City('KUL', 'Kuala Lumpur', 2.75, 101.71),
  City('PEN', 'Penang', 5.30, 100.28),
  City('LGK', 'Langkawi', 6.33, 99.73),
  City('JHB', 'Johor Bahru', 1.64, 103.67),
  City('KBR', 'Kota Bharu', 6.17, 102.29),
  City('TGG', 'Kuala Terengganu', 5.38, 103.10),
  City('KCH', 'Kuching', 1.48, 110.35),
  City('BKI', 'Kota Kinabalu', 5.94, 116.05),
];

/// The 12 cities that have a picture and a passport stamp.
const destinations = [
  City('SIN', 'Singapore', 1.36, 103.99),
  City('BKK', 'Bangkok', 13.69, 100.75),
  City('DPS', 'Bali', -8.75, 115.17),
  City('HKG', 'Hong Kong', 22.31, 113.91),
  City('TPE', 'Taipei', 25.08, 121.23),
  City('DEL', 'Delhi', 28.56, 77.10),
  City('NRT', 'Tokyo', 35.76, 140.39),
  City('DXB', 'Dubai', 25.25, 55.36),
  City('CAI', 'Cairo', 30.12, 31.41),
  City('IST', 'Istanbul', 41.26, 28.74),
  City('CDG', 'Paris', 49.01, 2.55),
  City('LHR', 'London', 51.47, -0.45),
];

City cityOf(String code) => [
  ...destinations,
  ...homeCities,
].firstWhere((c) => c.code == code, orElse: () => homeCities.first);

double _rad(double deg) => deg * pi / 180;

/// Distance over the curved surface of the Earth (haversine formula), in km.
double distanceKm(City a, City b) {
  final dLat = _rad(b.lat - a.lat), dLon = _rad(b.lon - a.lon);
  final h =
      pow(sin(dLat / 2), 2) +
      cos(_rad(a.lat)) * cos(_rad(b.lat)) * pow(sin(dLon / 2), 2);
  return 2 * 6371 * asin(sqrt(h));
}

/// The four cities that best fit the focus length: about 100 km per minute, so
/// 25 minutes goes roughly as far as Hong Kong. Cities without a stamp come
/// first, and the last destination comes at the end so that it is not repeated.
List<City> fittingCities(
  City home,
  int minutes, {
  Set<String> visited = const {},
  String? last,
}) {
  final target = minutes * 100.0;
  double miss(City c) => (distanceKm(home, c) - target).abs();
  final fits = ([
    ...destinations,
  ]..sort((a, b) => miss(a).compareTo(miss(b)))).take(4).toList();
  return [
    ...fits.where((c) => c.code != last && !visited.contains(c.code)),
    ...fits.where((c) => c.code != last && visited.contains(c.code)),
    ...fits.where((c) => c.code == last),
  ];
}
