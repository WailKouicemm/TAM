import 'dart:typed_data';
import 'package:http/http.dart' as http;
import '../models/departure.dart';
import '../proto/proto_decoder.dart';

const _gtfsRtUrl = 'https://data.montpellier3m.fr/GTFS/Urbain/TripUpdate.pb';

// ALLER (Maison → Travail)
// Tram 5 à Pôle Chimie Balard, direction Grès de Montpellier
const stopChimieBalardAller = {'2463'};
// Bus 15 à Saint-Éloi, direction Sabines
const stopStEloiBusAller = {'543'};

// RETOUR (Travail → Maison)
// Bus 15 à Cinsaults, direction Gare Sud de France
const stopCinsaultsRetour = {'138'};
// Tram 5 à Saint-Éloi, direction Clapiers
const stopStEloiTramRetour = {'2490'};

class TamService {
  Future<List<Departure>> fetchDepartures() async {
    final response = await http
        .get(Uri.parse(_gtfsRtUrl))
        .timeout(const Duration(seconds: 10));
    if (response.statusCode != 200) {
      throw Exception('Erreur HTTP ${response.statusCode}');
    }
    return _parse(response.bodyBytes);
  }

  List<Departure> _parse(Uint8List bytes) {
    final departures = <Departure>[];
    final feed = ProtoDecoder(bytes);
    while (feed.hasMore) {
      try {
        final (field, wire) = feed.readTag();
        if (field == 2 && wire == 2) {
          _parseEntity(feed.readBytes(), departures);
        } else {
          feed.skip(wire);
        }
      } catch (_) {
        break;
      }
    }
    final now = DateTime.now();
    return departures
        .where((d) => d.arrivalTime.isAfter(now))
        .toList()
      ..sort((a, b) => a.arrivalTime.compareTo(b.arrivalTime));
  }

  void _parseEntity(Uint8List bytes, List<Departure> out) {
    final dec = ProtoDecoder(bytes);
    while (dec.hasMore) {
      try {
        final (field, wire) = dec.readTag();
        if (field == 3 && wire == 2) {
          _parseTripUpdate(dec.readBytes(), out);
        } else {
          dec.skip(wire);
        }
      } catch (_) {
        break;
      }
    }
  }

  void _parseTripUpdate(Uint8List bytes, List<Departure> out) {
    final dec = ProtoDecoder(bytes);
    String routeId = '';
    final updates = <_StopTimeUpdate>[];
    while (dec.hasMore) {
      try {
        final (field, wire) = dec.readTag();
        if (field == 1 && wire == 2) {
          routeId = _parseTripDescriptor(dec.readBytes());
        } else if (field == 2 && wire == 2) {
          final u = _parseStopTimeUpdate(dec.readBytes());
          if (u != null) updates.add(u);
        } else {
          dec.skip(wire);
        }
      } catch (_) {
        break;
      }
    }
    final allStops = {
      ...stopChimieBalardAller,
      ...stopStEloiBusAller,
      ...stopCinsaultsRetour,
      ...stopStEloiTramRetour,
    };
    for (final u in updates) {
      if (allStops.contains(u.stopId)) {
        out.add(Departure(
          stopId: u.stopId,
          routeId: routeId,
          headsign: '',
          arrivalTime: DateTime.fromMillisecondsSinceEpoch(u.time * 1000),
        ));
      }
    }
  }

  String _parseTripDescriptor(Uint8List bytes) {
    final dec = ProtoDecoder(bytes);
    String routeId = '';
    while (dec.hasMore) {
      try {
        final (field, wire) = dec.readTag();
        if (field == 5 && wire == 2) {
          routeId = dec.readString();
        } else {
          dec.skip(wire);
        }
      } catch (_) {
        break;
      }
    }
    return routeId;
  }

  _StopTimeUpdate? _parseStopTimeUpdate(Uint8List bytes) {
    final dec = ProtoDecoder(bytes);
    String stopId = '';
    int time = 0;
    while (dec.hasMore) {
      try {
        final (field, wire) = dec.readTag();
        if (field == 4 && wire == 2) {
          stopId = dec.readString();
        } else if (field == 2 && wire == 2) {
          time = _parseStopTimeEvent(dec.readBytes());
        } else if (field == 3 && wire == 2) {
          if (time == 0) time = _parseStopTimeEvent(dec.readBytes());
        } else {
          dec.skip(wire);
        }
      } catch (_) {
        break;
      }
    }
    if (stopId.isEmpty || time == 0) return null;
    return _StopTimeUpdate(stopId: stopId, time: time);
  }

  int _parseStopTimeEvent(Uint8List bytes) {
    final dec = ProtoDecoder(bytes);
    int time = 0;
    while (dec.hasMore) {
      try {
        final (field, wire) = dec.readTag();
        if (field == 2 && wire == 0) {
          time = dec.readVarint();
        } else {
          dec.skip(wire);
        }
      } catch (_) {
        break;
      }
    }
    return time;
  }
}

class _StopTimeUpdate {
  final String stopId;
  final int time;
  _StopTimeUpdate({required this.stopId, required this.time});
}
