import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'common.dart';
import 'data.dart';

/// Month summary on the Transactions page:
/// total + vs-last-month chip, month progress, daily average and today's spend.
/// Shows a friendly "no spending yet" state with an add button when the month is empty.
class SummaryCard extends StatelessWidget {
  const SummaryCard({super.key, required this.onAdd});
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final n = DateTime.now();
    final today = DateTime(n.year, n.month, n.day);
    final month = DateFormat('MMMM').format(today);
    final total = s.monthTotal(today);
    final empty = s.monthCount(today) == 0;
    final days = DateUtils.getDaysInMonth(today.year, today.month);
    final left = days - today.day;
    final todayCount = s.countOn(today);

    return Container(
      padding: const EdgeInsets.fromLTRB(22, 20, 22, 20),
      decoration: cardBox(28),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Flexible(
            child: Text('Spent in $month',
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 14, fontWeight: FontWeight.w600, color: kMuted)),
          ),
          if (!empty) _vsChip(s, today),
        ]),
        const SizedBox(height: 4),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(s.fmt(total),
                      style: TextStyle(
                        fontSize: 23,
                        fontWeight: FontWeight.w700,
                        color: empty ? kMuted : kRed)),
        ),
        if (empty)
        const Padding(
          padding: EdgeInsets.only(top: 2),
          child: Text('No spending yet this month',
                        style: TextStyle(fontSize: 14, color: kMuted)),
        ),
        const SizedBox(height: 14),
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Text('Day ${today.day} of $days',
               style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: kMuted)),
          Text(left == 0 ? 'Last day' : '$left ${left == 1 ? 'day' : 'days'} left',
               style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: kMuted)),
        ]),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(3),
          child: LinearProgressIndicator(
            value: today.day / days,
            minHeight: 6,
            backgroundColor: kTrack,
            color: kAccent,
          ),
        ),
        const SizedBox(height: 16),
        const Divider(height: 1, color: Color(0xFFE3DFD7)),
        const SizedBox(height: 14),
        IntrinsicHeight(
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Expanded(
              child: _stat(
                'Daily average',
                empty ? '—' : s.fmt(s.dailyAverage(today)),
                empty
                ? 'Starts with your first expense'
                : '${today.day} ${today.day == 1 ? 'day' : 'days'} so far',
                color: kAccent,
              ),
            ),
            Container(width: 1, color: const Color(0xFFE3DFD7), margin: const EdgeInsets.symmetric(horizontal: 16)),
            Expanded(
              child: _stat(
                'Today',
                todayCount == 0 && empty ? '—' : s.fmt(s.spentOn(today)),
                todayCount == 0
                ? (empty ? 'Nothing spent today' : 'No transactions today')
                : '$todayCount ${todayCount == 1 ? 'transaction' : 'transactions'}',
              ),
            ),
          ]),
        ),
        if (empty) ...[
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            height: 48,
            child: OutlinedButton.icon(
              onPressed: onAdd,
              icon: const Icon(Icons.add, size: 18),
              label: const Text('Add your first expense'),
              style: OutlinedButton.styleFrom(
                foregroundColor: kAccent,
                side: const BorderSide(color: kAccent, width: 1.5),
                textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              ),
            ),
          ),
        ],
      ]),
    );
  }

  /// "↓ 8% vs Oct": spending so far this month compared with the same days last month.
  Widget _vsChip(AppState s, DateTime today) {
    final pct = s.vsLastMonth(today);
    if (pct == null) return const SizedBox.shrink();
    final r = pct.round();
    if (r == 0) return const SizedBox.shrink();
    final down = r < 0;
    final prev = DateFormat('MMM').format(DateTime(today.year, today.month - 1));
    final fg = down ? const Color(0xFF15803D) : kRed;
    return Semantics(
      label: '${down ? 'Down' : 'Up'} ${r.abs()} percent versus $prev, same days',
      child: ExcludeSemantics(
        child: Container(
          height: 26,
          padding: const EdgeInsets.symmetric(horizontal: 10),
          decoration: BoxDecoration(
            color: down ? const Color(0xFFE3F2E7) : const Color(0xFFFDE8E8),
            borderRadius: BorderRadius.circular(13),
          ),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Icon(down ? Icons.arrow_downward : Icons.arrow_upward, size: 13, color: fg),
            const SizedBox(width: 4),
            Text('${r.abs()}% vs $prev',
                 style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: fg)),
          ]),
        ),
      ),
    );
  }

  Widget _stat(String label, String value, String sub, {Color color = kInk}) =>
    Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(label,
             style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: kMuted)),
      const SizedBox(height: 2),
      FittedBox(
        fit: BoxFit.scaleDown,
        alignment: Alignment.centerLeft,
        child: Text(value,
                      style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: color)),
      ),
      const SizedBox(height: 2),
      Text(sub, style: const TextStyle(fontSize: 12, color: kMuted)),
    ]);
}
