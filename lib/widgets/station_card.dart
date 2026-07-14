import 'package:flutter/material.dart';
import '../models/departure.dart';

class StationCard extends StatelessWidget {
  final String stationName;
  final String subtitle;
  final IconData icon;
  final Color color;
  final List<Departure> departures;

  const StationCard({
    super.key,
    required this.stationName,
    required this.subtitle,
    required this.icon,
    required this.color,
    required this.departures,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(icon, color: color, size: 28),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(stationName,
                          style: const TextStyle(
                              fontSize: 17, fontWeight: FontWeight.bold)),
                      Text(subtitle,
                          style: TextStyle(
                              fontSize: 12, color: Colors.grey[600])),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            if (departures.isEmpty)
              Center(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  child: Text('Aucun départ imminent',
                      style: TextStyle(color: Colors.grey[500])),
                ),
              )
            else
              ...departures.take(4).map((d) => _DepartureRow(d: d, color: color)),
          ],
        ),
      ),
    );
  }
}

class _DepartureRow extends StatelessWidget {
  final Departure d;
  final Color color;

  const _DepartureRow({required this.d, required this.color});

  @override
  Widget build(BuildContext context) {
    final mins = d.minutesLeft;
    final label = mins <= 0 ? 'maintenant' : '$mins min';
    final isUrgent = mins <= 2;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: isUrgent ? Colors.red : color,
              borderRadius: BorderRadius.circular(10),
            ),
            alignment: Alignment.center,
            child: Text(
              label,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 12,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                _formatTime(d.arrivalTime),
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
              if (d.routeId.isNotEmpty)
                Text('Ligne ${d.routeId}',
                    style: TextStyle(fontSize: 12, color: Colors.grey[600])),
            ],
          ),
        ],
      ),
    );
  }

  String _formatTime(DateTime dt) {
    final h = dt.hour.toString().padLeft(2, '0');
    final m = dt.minute.toString().padLeft(2, '0');
    return '$h:$m';
  }
}
