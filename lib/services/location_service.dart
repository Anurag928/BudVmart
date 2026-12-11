import 'package:geolocator/geolocator.dart';

class LocationService {
  /// Asks for location permission (and the GPS switch). Returns null when ready, otherwise a message to show.
  static Future<String?> ensure() async {
    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        return 'Turn on your phone\'s location (GPS) to continue.';
      }
      var p = await Geolocator.checkPermission();
      if (p == LocationPermission.denied) p = await Geolocator.requestPermission();
      if (p == LocationPermission.denied) return 'Location permission was denied.';
      if (p == LocationPermission.deniedForever) {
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

  static Stream<Position> stream() => Geolocator.getPositionStream(
        locationSettings: const LocationSettings(accuracy: LocationAccuracy.high, distanceFilter: 25),
      );

  static double km(double lat1, double lng1, double lat2, double lng2) =>
      Geolocator.distanceBetween(lat1, lng1, lat2, lng2) / 1000;

  static Future<void> openSettings() => Geolocator.openAppSettings();
}
