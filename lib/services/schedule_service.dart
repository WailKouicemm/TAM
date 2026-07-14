import 'dart:convert';
import 'package:flutter/services.dart';
import '../models/departure.dart';

class ScheduleService {
  static Map<String, dynamic>? _data;

  static Future<void> load() async {
    if (_data != null) return;
    final raw = await rootBundle.loadString('assets/gtfs_schedule.json');
    _data = json.decode(raw) as Map<String, dynamic>;
  }

  /// Returns upcoming theoretical departures for [stopId] from now,
  /// limited to [maxResults]. Returns trip_id so RT can override them.
  static List<TheoreticalDep> upcoming(String stopId, {int maxResults = 8}) {
    if (_data == null) return [];

    final today = _todayStr();
    final activeSvcs = _activeServices(today);
    if (activeSvcs.isEmpty) return [];

    final stopsMap = _data!['stops'] as Map<String, dynamic>? ?? {};
    final stopData = stopsMap[stopId] as Map<String, dynamic>? ?? {};

    final now = DateTime.now();
    final results = <TheoreticalDep>[];

    for (final svcId in activeSvcs) {
      final deps = stopData[svcId] as List<dynamic>? ?? [];
      for (final dep in deps) {
        final timeStr = dep['t'] as String;
        final tripId = dep['i'] as String;
        final dt = _parseTime(timeStr, now);
        if (dt != null && dt.isAfter(now)) {
          results.add(TheoreticalDep(tripId: tripId, time: dt));
        }
      }
    }

    results.sort((a, b) => a.time.compareTo(b.time));
    return results.take(maxResults).toList();
  }

  static Set<String> _activeServices(String dateStr) {
    final svcDates = _data!['service_dates'] as Map<String, dynamic>? ?? {};
    final list = svcDates[dateStr] as List<dynamic>? ?? [];
    return list.cast<String>().toSet();
  }

  static String _todayStr() {
    final now = DateTime.now();
    return '${now.year}${now.month.toString().padLeft(2,'0')}${now.day.toString().padLeft(2,'0')}';
  }

  static DateTime? _parseTime(String hhmm, DateTime base) {
    final parts = hhmm.split(':');
    if (parts.length < 2) return null;
    int h = int.tryParse(parts[0]) ?? -1;
    final m = int.tryParse(parts[1]) ?? -1;
    if (h < 0 || m < 0) return null;
    // GTFS allows hours >= 24 for trips past midnight
    final day = base.day + (h ~/ 24);
    h = h % 24;
    return DateTime(base.year, base.month, day, h, m);
  }
}

class TheoreticalDep {
  final String tripId;
  final DateTime time;
  TheoreticalDep({required this.tripId, required this.time});
}

/// Merge theoretical schedule with real-time overrides.
/// RT departures (keyed by stopId) override theoretical times when the
/// RT arrival is within 3 minutes of the theoretical time (same trip).
List<Departure> mergeSchedules({
  required String stopId,
  required List<TheoreticalDep> theoretical,
  required List<Departure> realtime,
  required String routeId,
}) {
  final merged = <Departure>[];
  final usedRt = <int>{};

  for (final th in theoretical) {
    // Find a matching RT departure (within 4 min of theoretical time)
    int? matchIdx;
    for (int i = 0; i < realtime.length; i++) {
      if (usedRt.contains(i)) continue;
      final diff = realtime[i].arrivalTime.difference(th.time).inMinutes.abs();
      if (diff <= 4) { matchIdx = i; break; }
    }
    if (matchIdx != null) {
      usedRt.add(matchIdx);
      merged.add(realtime[matchIdx]); // use RT time
    } else {
      merged.add(Departure(
        stopId: stopId,
        routeId: routeId,
        headsign: '',
        arrivalTime: th.time,
        isRealtime: false,
      ));
    }
  }

  // Add any RT departure not matched to a theoretical slot
  for (int i = 0; i < realtime.length; i++) {
    if (!usedRt.contains(i)) merged.add(realtime[i]);
  }

  merged.sort((a, b) => a.arrivalTime.compareTo(b.arrivalTime));
  return merged;
}
