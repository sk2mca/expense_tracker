import 'dart:math';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'common.dart';
import 'data.dart';

enum ReportType {
  monthly('Monthly report', Icons.calendar_month),
  yearly('Yearly report', Icons.event_note);

  const ReportType(this.label, this.icon);
  final String label;
  final IconData icon;
}

class ReportScreen extends StatefulWidget {
  const ReportScreen({super.key});
  @override
  State<ReportScreen> createState() => _ReportState();
}

class _ReportState extends State<ReportScreen> {
  late DateTime _m;
  late final DateTime _now;
  ReportType _type = ReportType.monthly;

  bool get _yearly => _type == ReportType.yearly;

  @override
  void initState() {
    super.initState();
    final n = DateTime.now();
    _now = DateTime(n.year, n.month);
    _m = _now;
  }

  /// Steps one month (monthly) or one year (yearly); never past the current month.
  void _step(int d) => setState(() {
    var n = _yearly ? DateTime(_m.year + d, _m.month) : DateTime(_m.year, _m.month + d);
    if (n.isAfter(_now)) n = _now;
    _m = n;
  });

  bool get _canGoNext => _yearly ? _m.year < _now.year : _m.isBefore(_now);

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final spend = _yearly ? s.spendByTagYear(_m.year) : s.spendByTag(_m);
    final entries = spend.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
    final total = entries.fold(0.0, (a, e) => a + e.value);
    final isCurrent = _yearly ? _m.year == _now.year : !_m.isBefore(_now);
    final periodLabel = _yearly ? '${_m.year}' : DateFormat('MMMM y').format(_m);

    return Scaffold(
      appBar: AppBar(
        title: _TypeMenu(type: _type, onChanged: (t) => setState(() => _type = t)),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(0, 8, 0, 24),
        children: [
          Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            IconButton(
              tooltip: _yearly ? 'Previous year' : 'Previous month',
              icon: const Icon(Icons.chevron_left),
              onPressed: () => _step(-1)),
            SizedBox(
              width: 160,
              child: Text(periodLabel,
                          textAlign: TextAlign.center,
                          style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
            ),
            IconButton(
              tooltip: _yearly ? 'Next year' : 'Next month',
              icon: const Icon(Icons.chevron_right),
              onPressed: _canGoNext ? () => _step(1) : null),
          ]),
          const SizedBox(height: 8),
          Center(
            child: SizedBox(
              width: 200,
              height: 200,
              child: CustomPaint(
                painter: _Donut(entries.map((e) => (e.key.color, e.value)).toList()),
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 52),
                    child: FittedBox(
                      child: Column(mainAxisSize: MainAxisSize.min, children: [
                        const Text('Spent', style: TextStyle(fontSize: 12, color: kMuted)),
                        Text(s.fmt(total),
                             style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700)),
                      ]),
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              decoration: cardBox(16),
              child: Column(children: [
                if (_yearly) ...[
                  _avgRow(
                    'Daily average',
                    '${isCurrent ? 'Year to date' : 'Full year'} · ${s.avgDaysYear(_m.year)} days',
                    s.fmt(s.dailyAverageYear(_m.year))),
                  const Divider(height: 1, color: Color(0xFFEEEAE2)),
                  _avgRow(
                    'Monthly average',
                    '${isCurrent ? 'Year to date' : 'Full year'} · ${s.avgMonthsYear(_m.year)} months',
                    s.fmt(s.monthlyAverageYear(_m.year))),
                ] else
                _avgRow(
                  'Daily average',
                  '${isCurrent ? 'Month to date' : 'Full month'} · ${s.avgDays(_m)} days',
                  s.fmt(s.dailyAverage(_m))),
              ]),
            ),
          ),
          const SizedBox(height: 8),
          if (entries.isEmpty)
          Padding(
            padding: const EdgeInsets.all(32),
            child: Center(
              child: Text(_yearly ? 'No spending this year.' : 'No spending this month.',
                              style: const TextStyle(color: kMuted, fontSize: 16))),
          ),
          for (final e in entries)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
            child: Column(children: [
              Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                TagChip(e.key),
                Text.rich(TextSpan(
                  text: s.fmt(e.value),
                  style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
                  children: [
                    TextSpan(
                      text: '  ${(e.value / total * 100).round()}%',
                      style: const TextStyle(color: kMuted, fontWeight: FontWeight.w500),
                    ),
                  ],
                )),
              ]),
              const SizedBox(height: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: e.value / total,
                  minHeight: 8,
                  backgroundColor: kTrack,
                  color: e.key.color,
                ),
              ),
            ]),
          ),
        ],
      ),
    );
  }

  Widget _avgRow(String label, String sub, String value) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 12),
    child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(label, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
        const SizedBox(height: 2),
        Text(sub, style: const TextStyle(fontSize: 13, color: kMuted)),
      ]),
      Text(value,
               style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: kAccent)),
    ]),
  );
}

/// Report-type selector: same look and behaviour as the profile selector on the Transactions page.
class _TypeMenu extends StatelessWidget {
  const _TypeMenu({required this.type, required this.onChanged});
  final ReportType type;
  final ValueChanged<ReportType> onChanged;

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<ReportType>(
      tooltip: 'Switch report type',
      offset: const Offset(0, 48),
      onSelected: onChanged,
      itemBuilder: (_) => [
        for (final t in ReportType.values)
        PopupMenuItem(
          value: t,
          child: Row(children: [
            SizedBox(width: 28, child: t == type ? const Icon(Icons.check, size: 18) : null),
            Text(t.label),
          ]),
        ),
      ],
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 260, minHeight: 48),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(type.icon, size: 28),
          const SizedBox(width: 8),
          Flexible(
            child: Text(type.label,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700)),
          ),
          const Icon(Icons.arrow_drop_down),
        ]),
      ),
    );
  }
}

class _Donut extends CustomPainter {
  _Donut(this.parts);
  final List<(Color, double)> parts;

  @override
  void paint(Canvas canvas, Size size) {
    final total = parts.fold(0.0, (a, p) => a + p.$2);
    final rect = Rect.fromCircle(center: size.center(Offset.zero), radius: size.width / 2 - 13);
    final p = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 26
      ..isAntiAlias = true;
    if (total == 0) {
      p.color = kTrack;
      canvas.drawCircle(rect.center, rect.width / 2, p);
      return;
    }
    var start = -pi / 2;
    for (final part in parts) {
      final sweep = part.$2 / total * 2 * pi;
      p.color = part.$1;
      canvas.drawArc(rect, start, max(sweep - 0.03, 0.001), false, p);
      start += sweep;
    }
  }

  @override
  bool shouldRepaint(covariant _Donut old) => true;
}
