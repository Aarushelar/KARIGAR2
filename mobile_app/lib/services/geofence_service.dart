import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';
import '../models/app_models.dart';

class GeofenceService {
  static final GeofenceService instance = GeofenceService._init();

  GeofenceService._init();

  /// Calculates geodesic distance between two points in meters
  double calculateDistance(double lat1, double lon1, double lat2, double lon2) {
    const double earthRadius = 6371000; // in meters
    final dLat = (lat2 - lat1) * (pi / 180.0);
    final dLon = (lon2 - lon1) * (pi / 180.0);

    final a = sin(dLat / 2) * sin(dLat / 2) +
        cos(lat1 * (pi / 180.0)) * cos(lat2 * (pi / 180.0)) *
        sin(dLon / 2) * sin(dLon / 2);

    final c = 2 * atan2(sqrt(a), sqrt(1 - a));
    return earthRadius * c;
  }

  /// Request location permission safely
  Future<bool> checkPermission() async {
    try {
      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          return false;
        }
      }
      if (permission == LocationPermission.deniedForever) {
        return false;
      }
      return true;
    } catch (e) {
      debugPrint('Location permission check error: $e');
      return false;
    }
  }

  /// Get current user coordinates (with fallback)
  Future<Map<String, double>?> getCurrentPosition() async {
    try {
      final hasPermission = await checkPermission();
      if (!hasPermission) {
        // Fallback default: near Green Villa (Site A) in Gurugram
        return {'latitude': 28.4595, 'longitude': 77.0266};
      }

      final position = await Geolocator.getCurrentPosition(
        timeLimit: const Duration(seconds: 4),
      );
      return {'latitude': position.latitude, 'longitude': position.longitude};
    } catch (e) {
      debugPrint('Geolocator fetch error, using default location: $e');
      return {'latitude': 28.4595, 'longitude': 77.0266};
    }
  }

  /// Auto-detect site by geofence radius (default 150m)
  Future<SiteModel?> detectCurrentSite(List<SiteModel> sites, {double? mockLat, double? mockLon}) async {
    if (sites.isEmpty) return null;

    double lat;
    double lon;

    if (mockLat != null && mockLon != null) {
      lat = mockLat;
      lon = mockLon;
    } else {
      final pos = await getCurrentPosition();
      if (pos == null) return sites.first;
      lat = pos['latitude']!;
      lon = pos['longitude']!;
    }

    for (final site in sites) {
      final distance = calculateDistance(lat, lon, site.latitude, site.longitude);
      if (distance <= site.geofenceRadius) {
        debugPrint('[GEOFENCE] Auto-detected site: ${site.name} (distance: ${distance.toStringAsFixed(1)}m)');
        return site;
      }
    }

    debugPrint('[GEOFENCE] Outside all geofences. Closest site fallback.');
    return null;
  }
}
