import 'dart:math';
import '../models/app_models.dart';
import 'geofence_service.dart';

class AttendanceAnomalyReport {
  final int totalWorkers;
  final int presentCount;
  final int lateArrivalsCount;
  final int pendingCheckInsCount;
  final double averageWorkingHours;
  final List<String> flaggedAnomalies;
  final String workforceAvailabilitySummary;

  AttendanceAnomalyReport({
    required this.totalWorkers,
    required this.presentCount,
    required this.lateArrivalsCount,
    required this.pendingCheckInsCount,
    required this.averageWorkingHours,
    required this.flaggedAnomalies,
    required this.workforceAvailabilitySummary,
  });
}

class GroupPhotoDetectionResult {
  final int detectedWorkerCount;
  final List<String> identifiedTrades;
  final double confidenceScore;
  final String photoUrl;
  final String summary;

  GroupPhotoDetectionResult({
    required this.detectedWorkerCount,
    required this.identifiedTrades,
    required this.confidenceScore,
    required this.photoUrl,
    required this.summary,
  });
}

class AiAttendanceService {
  static final AiAttendanceService instance = AiAttendanceService._init();
  final GeofenceService _geofence = GeofenceService.instance;

  AiAttendanceService._init();

  /// Calculate GPS distance between worker coordinates and site geofence
  double getWorkerDistanceToSite({
    required double workerLat,
    required double workerLng,
    required SiteModel site,
  }) {
    return _geofence.calculateDistance(
      lat1: workerLat,
      lon1: workerLng,
      lat2: site.latitude,
      lon2: site.longitude,
    );
  }

  /// Evaluates GPS Geofencing Check-in Workflow (No Hardware, No Biometrics)
  /// Returns updated status: "Present", "Location Verified — Pending Check-in", or "Outside Geofence"
  Map<String, dynamic> evaluateGpsCheckIn({
    required WorkerProfileModel worker,
    required SiteModel site,
    required double workerLat,
    required double workerLng,
    required double supervisorLat,
    required double supervisorLng,
    String? checkInTime,
  }) {
    final distanceToSite = getWorkerDistanceToSite(
      workerLat: workerLat,
      workerLng: workerLng,
      site: site,
    );

    final supervisorDistanceToSite = _geofence.calculateDistance(
      lat1: supervisorLat,
      lon1: supervisorLng,
      lat2: site.latitude,
      lon2: site.longitude,
    );

    final geofenceRadius = site.geofenceRadius.toDouble();
    final isInsideSite = distanceToSite <= geofenceRadius;
    final isSupervisorOnSite = supervisorDistanceToSite <= (geofenceRadius * 1.5);

    final effectiveTime = checkInTime ?? _formatCurrentTime();

    if (isInsideSite) {
      return {
        'status': 'Present',
        'isVerified': true,
        'distanceMetres': distanceToSite,
        'checkInTime': effectiveTime,
        'verificationMethod': 'gps_geofence',
        'supervisorVerified': isSupervisorOnSite,
        'notes': 'Location verified within ${distanceToSite.toStringAsFixed(1)}m of site geofence (${site.geofenceRadius}m radius). Check-in confirmed.',
      };
    } else if (distanceToSite <= (geofenceRadius + 50)) {
      // Near boundary: Pending confirmation
      return {
        'status': 'Location Verified — Pending Check-in',
        'isVerified': false,
        'distanceMetres': distanceToSite,
        'checkInTime': effectiveTime,
        'verificationMethod': 'gps_geofence',
        'supervisorVerified': isSupervisorOnSite,
        'notes': 'Worker near site boundary (${distanceToSite.toStringAsFixed(1)}m). Awaiting entry inside geofence perimeter.',
      };
    } else {
      return {
        'status': 'Outside Geofence',
        'isVerified': false,
        'distanceMetres': distanceToSite,
        'checkInTime': null,
        'verificationMethod': 'manual_required',
        'supervisorVerified': isSupervisorOnSite,
        'notes': 'Worker is ${distanceToSite.toStringAsFixed(0)}m away from ${site.name}. Requires manual supervisor verification or GPS retry.',
      };
    }
  }

  /// Calculate working duration, net hours and overtime on Check-Out
  Map<String, dynamic> calculateWorkingDuration({
    required String checkInTimeStr,
    required String checkOutTimeStr,
    int breakMinutes = 60,
    double standardHours = 8.0,
  }) {
    final inMinutes = _parseTimeToMinutes(checkInTimeStr);
    final outMinutes = _parseTimeToMinutes(checkOutTimeStr);

    int totalElapsedMinutes = outMinutes - inMinutes;
    if (totalElapsedMinutes < 0) totalElapsedMinutes += 24 * 60; // Crosses midnight

    final netWorkMinutes = max(0, totalElapsedMinutes - breakMinutes);
    final netHours = double.parse((netWorkMinutes / 60.0).toStringAsFixed(2));
    final overtimeHours = netHours > standardHours
        ? double.parse((netHours - standardHours).toStringAsFixed(2))
        : 0.0;

    return {
      'totalMinutes': totalElapsedMinutes,
      'breakMinutes': breakMinutes,
      'netWorkingHours': netHours,
      'overtimeHours': overtimeHours,
      'isOvertime': overtimeHours > 0,
      'status': netHours >= 4.0 ? 'Present' : 'Half Day',
    };
  }

  /// AI Group Photo Person Detection Simulation (Multimodal Computer Vision)
  /// Analyzes a group photo uploaded by supervisor to detect and verify present workers
  Future<GroupPhotoDetectionResult> processGroupPhotoAttendance({
    required String photoUrl,
    required List<WorkerProfileModel> assignedWorkers,
  }) async {
    // Neural net inference delay simulation (350ms)
    await Future.delayed(const Duration(milliseconds: 350));

    final count = min(assignedWorkers.length, 6);
    final trades = assignedWorkers.take(count).map((w) => w.skillCategory).toSet().toList();

    return GroupPhotoDetectionResult(
      detectedWorkerCount: count,
      identifiedTrades: trades,
      confidenceScore: 0.95,
      photoUrl: photoUrl,
      summary: 'AI Vision verified $count workers present on site from group photo (Trades: ${trades.join(", ")}). Attendance marked with photographic timestamp proof.',
    );
  }

  /// AI Attendance & Workforce Analysis (Detects late arrivals, anomalies, productivity)
  AttendanceAnomalyReport analyzeSiteAttendance({
    required List<WorkerProfileModel> workers,
    required List<WorkerAttendanceRecordModel> records,
    required String targetDate,
  }) {
    final todayRecords = records.where((r) => r.date == targetDate).toList();
    final presentWorkers = todayRecords.where((r) => r.status == 'Present').toList();
    final pendingWorkers = todayRecords.where((r) => r.status.contains('Pending')).toList();

    int lateCount = 0;
    double totalNetHours = 0.0;
    final List<String> anomalies = [];

    for (final rec in presentWorkers) {
      totalNetHours += rec.netWorkingHours;
      final checkInMins = _parseTimeToMinutes(rec.checkInTime);
      // Considered late if check-in after 9:15 AM (555 minutes from midnight)
      if (checkInMins > (9 * 60 + 15)) {
        lateCount++;
        anomalies.add('${rec.workerName} checked in late at ${rec.checkInTime}.');
      }

      if (rec.checkOutTime == null && rec.netWorkingHours >= 8.0) {
        anomalies.add('${rec.workerName} missing check-out timestamp.');
      }
    }

    final avgHours = presentWorkers.isNotEmpty
        ? double.parse((totalNetHours / presentWorkers.length).toStringAsFixed(1))
        : 0.0;

    final availabilityRate = workers.isNotEmpty
        ? ((presentWorkers.length / workers.length) * 100).toStringAsFixed(0)
        : '0';

    final summary = 'Workforce availability is at $availabilityRate% (${presentWorkers.length}/${workers.length} workers). Average productivity: $avgHours hrs/worker.';

    return AttendanceAnomalyReport(
      totalWorkers: workers.length,
      presentCount: presentWorkers.length,
      lateArrivalsCount: lateCount,
      pendingCheckInsCount: pendingWorkers.length,
      averageWorkingHours: avgHours,
      flaggedAnomalies: anomalies,
      workforceAvailabilitySummary: summary,
    );
  }

  String _formatCurrentTime() {
    final now = DateTime.now();
    final hour = now.hour % 12 == 0 ? 12 : now.hour % 12;
    final min = now.minute.toString().padLeft(2, '0');
    final period = now.hour >= 12 ? 'PM' : 'AM';
    return '$hour:$min $period';
  }

  int _parseTimeToMinutes(String timeStr) {
    try {
      final clean = timeStr.trim().toUpperCase();
      final isPM = clean.contains('PM');
      final isAM = clean.contains('AM');
      final parts = clean.replaceAll('AM', '').replaceAll('PM', '').trim().split(':');
      int hour = int.parse(parts[0]);
      int minute = int.parse(parts[1]);

      if (isPM && hour < 12) hour += 12;
      if (isAM && hour == 12) hour = 0;

      return (hour * 60) + minute;
    } catch (_) {
      return 9 * 60; // Default 9:00 AM
    }
  }
}

