class Departure {
  final String stopId;
  final String routeId;
  final String headsign;
  final DateTime arrivalTime;
  final bool isRealtime;

  Departure({
    required this.stopId,
    required this.routeId,
    required this.headsign,
    required this.arrivalTime,
    this.isRealtime = true,
  });

  int get minutesLeft {
    final diff = arrivalTime.difference(DateTime.now()).inSeconds;
    return (diff / 60).ceil();
  }

  bool get isImminent => minutesLeft <= 1;
  bool get isDeparted => minutesLeft < 0;
}
