import 'dart:convert';
import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;

class LocationService {
  /// Asks for location permission (and the GPS switch). Returns null when ready, otherwise a message to show.
  static Future<String?> ensure() async {
    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        await Geolocator.openLocationSettings();
        return 'Turn on your phone\'s location (GPS), then tap the button again.';
      }
      var p = await Geolocator.checkPermission();
      if (p == LocationPermission.denied) p = await Geolocator.requestPermission();
      if (p == LocationPermission.denied) return 'Location permission was denied.';
      if (p == LocationPermission.deniedForever) {
        await Geolocator.openAppSettings();
        return 'Location is blocked. Allow it in Settings → Apps → BudvMart → Permissions.';
      }
      return null;
    } catch (e) {
      return 'Could not read location: $e';
    }
  }

  static Future<Position?> current() async {
    try {
      return await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(accuracy: LocationAccuracy.high, timeLimit: Duration(seconds: 20)),
      );
    } catch (_) {
      return null;
    }
  }

  /// Turns a GPS point into street / area / pincode. Tries the phone's geocoder first,
  /// then OpenStreetMap (free, no key) when that is missing or returns nothing.
  static Future<({String street, String area, String pin})> lookup(double lat, double lng) async {
    String street = '', area = '', pin = '';
    String join(Iterable<String?> xs) => xs.where((e) => e != null && e.trim().isNotEmpty).map((e) => e!.trim()).toSet().join(', ');
    try {
      final pm = await placemarkFromCoordinates(lat, lng);
      if (pm.isNotEmpty) {
        final m = pm.first;
        street = join([m.street, m.subLocality]);
        area = (m.locality ?? m.subAdministrativeArea ?? '').trim();
        pin = (m.postalCode ?? '').trim();
      }
    } catch (_) {}
    if (street.isEmpty && area.isEmpty) {
      try {
        final r = await http.get(
          Uri.parse('https://nominatim.openstreetmap.org/reverse?format=jsonv2&addressdetails=1&zoom=18&lat=$lat&lon=$lng'),
          headers: {'User-Agent': 'BudvMartApp/1.0', 'Accept-Language': 'en'},
        ).timeout(const Duration(seconds: 10));
        if (r.statusCode == 200) {
          final a = (jsonDecode(r.body)['address'] ?? {}) as Map;
          street = join([a['house_number'], a['road'] ?? a['pedestrian'] ?? a['residential'], a['neighbourhood'] ?? a['suburb']]);
          area = (a['suburb'] ?? a['city_district'] ?? a['city'] ?? a['town'] ?? a['village'] ?? a['state_district'] ?? '').toString();
          pin = (a['postcode'] ?? '').toString();
        }
      } catch (_) {}
    }
    return (street: street, area: area, pin: pin);
  }

  static Stream<Position> stream() => Geolocator.getPositionStream(
        locationSettings: const LocationSettings(accuracy: LocationAccuracy.high, distanceFilter: 25),
      );

  static double km(double lat1, double lng1, double lat2, double lng2) =>
      Geolocator.distanceBetween(lat1, lng1, lat2, lng2) / 1000;

  static Future<void> openSettings() => Geolocator.openAppSettings();
}
