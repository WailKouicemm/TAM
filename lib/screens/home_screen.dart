import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/departure.dart';
import '../services/tam_service.dart';
import '../services/schedule_service.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen>
    with SingleTickerProviderStateMixin {
  final _service = TamService();
  final _pageController = PageController();
  List<Departure> _all = [];
  bool _loading = true;
  bool _refreshing = false;
  String? _error;
  DateTime? _lastUpdate;
  int _tab = 0;
  Timer? _refreshTimer;
  Timer? _clockTimer;

  @override
  void initState() {
    super.initState();
    ScheduleService.load().then((_) => _fetch());
    _refreshTimer = Timer.periodic(const Duration(seconds: 30), (_) => _fetch());
    _clockTimer = Timer.periodic(const Duration(seconds: 10), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _pageController.dispose();
    _refreshTimer?.cancel();
    _clockTimer?.cancel();
    super.dispose();
  }

  Future<void> _fetch({bool manual = false}) async {
    if (!mounted) return;
    if (manual) HapticFeedback.lightImpact();
    setState(() { _refreshing = true; _error = null; });
    try {
      final all = await _service.fetchDepartures();
      if (!mounted) return;
      setState(() {
        _all = all;
        _loading = false;
        _refreshing = false;
        _lastUpdate = DateTime.now();
      });
    } catch (e) {
      if (!mounted) return;
      setState(() { _error = e.toString(); _loading = false; _refreshing = false; });
    }
  }

  List<Departure> _forStop(String stopId, String routeId) {
    final rt = _all.where((d) => d.stopId == stopId).toList();
    return mergeSchedules(
      stopId: stopId, theoretical: ScheduleService.upcoming(stopId),
      realtime: rt, routeId: routeId,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0A0E1A),
      body: SafeArea(
        child: Column(children: [
          _Header(
            refreshing: _refreshing,
            lastUpdate: _lastUpdate,
            onRefresh: () => _fetch(manual: true),
          ),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator(color: Color(0xFF4A90D9)))
                : PageView(
                    controller: _pageController,
                    onPageChanged: (i) {
                      HapticFeedback.selectionClick();
                      setState(() => _tab = i);
                    },
                    children: [
                      RefreshIndicator(
                        color: const Color(0xFF4A90D9),
                        backgroundColor: const Color(0xFF161C2E),
                        onRefresh: () => _fetch(manual: true),
                        child: SingleChildScrollView(
                          physics: const AlwaysScrollableScrollPhysics(),
                          padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                          child: _JourneyView(
                            steps: [
                              _StepData(step: 1, stopId: '2463', routeId: '5', type: TransitType.tram,
                                  station: 'Pôle Chimie Balard', direction: 'Grès de Montpellier'),
                              _StepData(step: 2, stopId: '543', routeId: '15', type: TransitType.bus,
                                  station: 'Saint-Éloi', direction: 'Sabines'),
                            ],
                            destination: 'Cinsaults · Travail',
                            departures: _forStop,
                          ),
                        ),
                      ),
                      RefreshIndicator(
                        color: const Color(0xFF4A90D9),
                        backgroundColor: const Color(0xFF161C2E),
                        onRefresh: () => _fetch(manual: true),
                        child: SingleChildScrollView(
                          physics: const AlwaysScrollableScrollPhysics(),
                          padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                          child: _JourneyView(
                            steps: [
                              _StepData(step: 1, stopId: '138', routeId: '15', type: TransitType.bus,
                                  station: 'Cinsaults', direction: 'Gare Sud de France'),
                              _StepData(step: 2, stopId: '2490', routeId: '5', type: TransitType.tram,
                                  station: 'Saint-Éloi', direction: 'Clapiers'),
                            ],
                            destination: 'Pôle Chimie Balard · Maison',
                            departures: _forStop,
                          ),
                        ),
                      ),
                    ],
                  ),
          ),
          _BottomNav(
            tab: _tab,
            onTabChanged: (t) {
              HapticFeedback.selectionClick();
              setState(() => _tab = t);
              _pageController.animateToPage(t,
                  duration: const Duration(milliseconds: 300),
                  curve: Curves.easeInOut);
            },
          ),
        ]),
      ),
    );
  }
}

// ─── HEADER ──────────────────────────────────────────────────────────────────

class _Header extends StatelessWidget {
  final bool refreshing;
  final DateTime? lastUpdate;
  final VoidCallback onRefresh;

  const _Header({required this.refreshing, required this.lastUpdate, required this.onRefresh});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 14, 16, 8),
      child: Row(children: [
        const Text('TAM', style: TextStyle(color: Color(0xFF4A90D9),
            fontWeight: FontWeight.w900, fontSize: 22, letterSpacing: 2)),
        const SizedBox(width: 8),
        const Text('Montpellier', style: TextStyle(color: Color(0xFF8898B8),
            fontWeight: FontWeight.w400, fontSize: 14)),
        const Spacer(),
        if (lastUpdate != null)
          Text(_fmt(lastUpdate!), style: const TextStyle(color: Color(0xFF4A6080), fontSize: 11)),
        const SizedBox(width: 10),
        GestureDetector(
          onTap: onRefresh,
          child: refreshing
              ? const SizedBox(width: 20, height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2, color: Color(0xFF4A90D9)))
              : Icon(Icons.refresh_rounded,
                  color: const Color(0xFF4A90D9).withValues(alpha: 0.8), size: 22),
        ),
      ]),
    );
  }

  String _fmt(DateTime dt) =>
      '${dt.hour.toString().padLeft(2,'0')}:${dt.minute.toString().padLeft(2,'0')}';
}

class _BottomNav extends StatelessWidget {
  final int tab;
  final ValueChanged<int> onTabChanged;
  const _BottomNav({required this.tab, required this.onTabChanged});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF0D1220),
        border: Border(top: BorderSide(color: const Color(0xFF1E2A40), width: 1)),
      ),
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
      child: Row(children: [
        _NavItem(icon: Icons.arrow_forward_rounded, label: 'Aller au travail',
            active: tab == 0, color: const Color(0xFF1A6BC4), onTap: () => onTabChanged(0)),
        const SizedBox(width: 12),
        _NavItem(icon: Icons.arrow_back_rounded, label: 'Retour maison',
            active: tab == 1, color: const Color(0xFF16794A), onTap: () => onTabChanged(1)),
      ]),
    );
  }
}

class _NavItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool active;
  final Color color;
  final VoidCallback onTap;
  const _NavItem({required this.icon, required this.label, required this.active,
      required this.color, required this.onTap});

  @override
  Widget build(BuildContext context) => Expanded(
    child: GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOut,
        height: 52,
        decoration: BoxDecoration(
          color: active ? color.withValues(alpha: 0.18) : const Color(0xFF111827),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: active ? color.withValues(alpha: 0.5) : const Color(0xFF1E2A40),
            width: 1.5,
          ),
        ),
        child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          Icon(icon, size: 18,
              color: active ? color : const Color(0xFF3A4D6A)),
          const SizedBox(width: 8),
          Text(label, style: TextStyle(
            color: active ? Colors.white : const Color(0xFF3A4D6A),
            fontWeight: active ? FontWeight.w700 : FontWeight.w400,
            fontSize: 13,
          )),
        ]),
      ),
    ),
  );
}

// ─── JOURNEY VIEW ─────────────────────────────────────────────────────────────

enum TransitType { tram, bus }

class _StepData {
  final int step;
  final String stopId;
  final String routeId;
  final TransitType type;
  final String station;
  final String direction;
  const _StepData({required this.step, required this.stopId, required this.routeId,
      required this.type, required this.station, required this.direction});
}

class _JourneyView extends StatelessWidget {
  final List<_StepData> steps;
  final String destination;
  final List<Departure> Function(String, String) departures;

  const _JourneyView({super.key, required this.steps, required this.destination, required this.departures});

  @override
  Widget build(BuildContext context) {
    return Column(children: [
      for (int i = 0; i < steps.length; i++) ...[
        _TransitCard(step: steps[i], deps: departures(steps[i].stopId, steps[i].routeId)),
        if (i < steps.length - 1) _ConnectorArrow(type: steps[i+1].type),
      ],
      const SizedBox(height: 12),
      _DestinationRow(label: destination),
    ]);
  }
}

// ─── TRANSIT CARD ─────────────────────────────────────────────────────────────

class _TransitCard extends StatelessWidget {
  final _StepData step;
  final List<Departure> deps;

  const _TransitCard({required this.step, required this.deps});

  Color get _color => step.type == TransitType.tram
      ? const Color(0xFF1A6BC4) : const Color(0xFFC0392B);

  Color get _colorLight => step.type == TransitType.tram
      ? const Color(0xFF4A90D9) : const Color(0xFFE74C3C);

  @override
  Widget build(BuildContext context) {
    final next = deps.isNotEmpty ? deps.first : null;
    final rest = deps.length > 1 ? deps.sublist(1, deps.length.clamp(0, 5)) : <Departure>[];

    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF111827),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _color.withValues(alpha: 0.3), width: 1),
      ),
      padding: const EdgeInsets.all(18),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        // Header
        Row(children: [
          _LineBadge(label: step.routeId, color: _color),
          const SizedBox(width: 12),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(step.station,
                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 16)),
            const SizedBox(height: 2),
            Text('dir. ${step.direction}',
                style: const TextStyle(color: Color(0xFF6B7FA3), fontSize: 12)),
          ])),
          _StepBadge(step: step.step),
        ]),
        const SizedBox(height: 20),

        // Hero countdown
        if (next == null)
          _NoService()
        else
          _HeroCountdown(dep: next, color: _colorLight),

        // Next departures
        if (rest.isNotEmpty) ...[
          const SizedBox(height: 16),
          const _SectionLabel('Suivants'),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8, runSpacing: 8,
            children: rest.map((d) => _NextChip(dep: d, color: _color)).toList(),
          ),
        ],
      ]),
    );
  }
}

class _HeroCountdown extends StatelessWidget {
  final Departure dep;
  final Color color;
  const _HeroCountdown({required this.dep, required this.color});

  @override
  Widget build(BuildContext context) {
    final mins = dep.minutesLeft;
    final isNow = mins <= 0;
    final isUrgent = mins <= 3 && !isNow;
    final bg = isNow ? const Color(0xFF0D5C2E) : isUrgent ? const Color(0xFF5C3A0D) : color.withValues(alpha: 0.15);
    final textColor = isNow ? const Color(0xFF00E676) : isUrgent ? const Color(0xFFFFB74D) : color;
    final label = isNow ? 'À quai' : '$mins';
    final unit = isNow ? '' : 'min';
    final h = dep.arrivalTime.hour.toString().padLeft(2,'0');
    final m = dep.arrivalTime.minute.toString().padLeft(2,'0');

    return Container(
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(14)),
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
      child: Row(children: [
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 300),
          transitionBuilder: (child, anim) => FadeTransition(
            opacity: anim, child: ScaleTransition(scale: anim, child: child)),
          child: Text(label,
            key: ValueKey(label),
            style: TextStyle(color: textColor, fontSize: 52,
                fontWeight: FontWeight.w800, height: 1),
          ),
        ),
        if (unit.isNotEmpty) ...[
          const SizedBox(width: 6),
          Text(unit, style: TextStyle(color: textColor.withValues(alpha: 0.7),
              fontSize: 18, fontWeight: FontWeight.w500)),
        ],
        const Spacer(),
        Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Text('$h:$m', style: const TextStyle(color: Color(0xFFB0BEC5),
              fontSize: 20, fontWeight: FontWeight.w600)),
          const SizedBox(height: 4),
          Row(mainAxisSize: MainAxisSize.min, children: [
            Icon(dep.isRealtime ? Icons.wifi_rounded : Icons.schedule_rounded,
                size: 12, color: dep.isRealtime ? const Color(0xFF00E676) : const Color(0xFF546E7A)),
            const SizedBox(width: 3),
            Text(dep.isRealtime ? 'Temps réel' : 'Horaire théo.',
                style: TextStyle(
                  color: dep.isRealtime ? const Color(0xFF00E676) : const Color(0xFF546E7A),
                  fontSize: 11,
                )),
          ]),
        ]),
      ]),
    );
  }
}

class _NextChip extends StatelessWidget {
  final Departure dep;
  final Color color;
  const _NextChip({required this.dep, required this.color});

  @override
  Widget build(BuildContext context) {
    final mins = dep.minutesLeft;
    final h = dep.arrivalTime.hour.toString().padLeft(2,'0');
    final m = dep.arrivalTime.minute.toString().padLeft(2,'0');

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(30),
        border: Border.all(color: color.withValues(alpha: 0.25)),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Text('$h:$m', style: const TextStyle(color: Color(0xFFCDD5E0),
            fontSize: 13, fontWeight: FontWeight.w600)),
        const SizedBox(width: 6),
        Text('$mins min', style: TextStyle(color: color.withValues(alpha: 0.8), fontSize: 11)),
        if (dep.isRealtime) ...[
          const SizedBox(width: 4),
          Icon(Icons.wifi_rounded, size: 10, color: const Color(0xFF00E676).withValues(alpha: 0.7)),
        ],
      ]),
    );
  }
}

class _LineBadge extends StatelessWidget {
  final String label;
  final Color color;
  const _LineBadge({required this.label, required this.color});

  @override
  Widget build(BuildContext context) => Container(
    width: 42, height: 42,
    decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(12)),
    alignment: Alignment.center,
    child: Text(label, style: const TextStyle(color: Colors.white,
        fontWeight: FontWeight.w900, fontSize: 16)),
  );
}

class _StepBadge extends StatelessWidget {
  final int step;
  const _StepBadge({required this.step});

  @override
  Widget build(BuildContext context) => Container(
    width: 26, height: 26,
    decoration: BoxDecoration(
      color: const Color(0xFF1E2A40),
      borderRadius: BorderRadius.circular(8),
      border: Border.all(color: const Color(0xFF2E3D58)),
    ),
    alignment: Alignment.center,
    child: Text('$step', style: const TextStyle(color: Color(0xFF6B7FA3),
        fontWeight: FontWeight.w700, fontSize: 12)),
  );
}

class _NoService extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(vertical: 20),
    alignment: Alignment.center,
    child: const Text('Aucun départ en vue',
        style: TextStyle(color: Color(0xFF4A6080), fontStyle: FontStyle.italic)),
  );
}

class _SectionLabel extends StatelessWidget {
  final String text;
  const _SectionLabel(this.text);
  @override
  Widget build(BuildContext context) => Text(text,
      style: const TextStyle(color: Color(0xFF4A6080), fontSize: 11,
          fontWeight: FontWeight.w600, letterSpacing: 1));
}

// ─── CONNECTOR ───────────────────────────────────────────────────────────────

class _ConnectorArrow extends StatelessWidget {
  final TransitType type;
  const _ConnectorArrow({required this.type});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 20),
      child: Row(children: [
        Container(width: 2, height: 28, color: const Color(0xFF1E2A40)),
        const SizedBox(width: 12),
        Icon(Icons.arrow_downward_rounded, color: const Color(0xFF2E3D58), size: 16),
        const SizedBox(width: 8),
        Text(
          type == TransitType.bus ? 'Correspondance bus' : 'Correspondance tram',
          style: const TextStyle(color: Color(0xFF3A4D6A), fontSize: 11),
        ),
      ]),
    );
  }
}

// ─── DESTINATION ─────────────────────────────────────────────────────────────

class _DestinationRow extends StatelessWidget {
  final String label;
  const _DestinationRow({required this.label});

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
    decoration: BoxDecoration(
      color: const Color(0xFF0D2918),
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: const Color(0xFF00E676).withValues(alpha: 0.15)),
    ),
    child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
      Icon(Icons.location_on_rounded, color: const Color(0xFF00E676).withValues(alpha: 0.7), size: 16),
      const SizedBox(width: 8),
      Text(label, style: const TextStyle(color: Color(0xFF00E676),
          fontWeight: FontWeight.w600, fontSize: 14)),
    ]),
  );
}
