import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'common.dart';
import 'data.dart';
import 'settings_screen.dart';
import 'tags_screen.dart';

DateTime _today() {
  final n = DateTime.now();
  return DateTime(n.year, n.month, n.day);
}

class _ProfileMenu extends StatelessWidget {
  const _ProfileMenu();

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    return PopupMenuButton<int>(
      tooltip: 'Switch profile',
      offset: const Offset(0, 48),
      onSelected: (id) {
        if (id == -1) {
          Navigator.push(
            context, MaterialPageRoute(builder: (_) => const SettingsScreen()));
        } else {
          s.selectProfile(id);
        }
      },
      itemBuilder: (_) => [
        for (final p in s.profiles)
        PopupMenuItem(
          value: p.id,
          child: Row(children: [
            SizedBox(
              width: 28,
              child: p.id == s.profileId ? const Icon(Icons.check, size: 18) : null),
            Text(p.name),
          ]),
        ),
        const PopupMenuDivider(),
        const PopupMenuItem(
          value: -1,
          child: Row(children: [
            SizedBox(width: 28, child: Icon(Icons.manage_accounts, size: 18)),
            Text('Manage profiles'),
          ]),
        ),
      ],
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 230, minHeight: 48),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          const Icon(Icons.account_circle, size: 28),
          const SizedBox(width: 8),
          Flexible(
            child: Text(s.profile.name,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700)),
          ),
          const Icon(Icons.arrow_drop_down),
        ]),
      ),
    );
  }
}

class TransactionsScreen extends StatelessWidget {
  const TransactionsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final today = _today();
    final days = <DateTime, List<Txn>>{};
    for (final t in s.txns) {
      days.putIfAbsent(t.date, () => []).add(t);
    }
    final keys = days.keys.toList()..sort((a, b) => b.compareTo(a));

    return Scaffold(
      appBar: AppBar(
        title: const _ProfileMenu(),
        actions: [
          IconButton(
            tooltip: 'Settings',
            icon: const Icon(Icons.settings),
            onPressed: () => Navigator.push(
              context, MaterialPageRoute(builder: (_) => const SettingsScreen())),
          ),
          const SizedBox(width: 4),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        tooltip: 'Add transaction',
        backgroundColor: kAccent,
        foregroundColor: Colors.white,
        shape: const CircleBorder(),
        onPressed: () => Navigator.push(
          context, MaterialPageRoute(builder: (_) => const AddTransactionScreen())),
        child: const Icon(Icons.add),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 96),
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 22),
            decoration: cardBox(28),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Flexible(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(s.fmt(s.monthTotal(today)),
                                  style: const TextStyle(
                                    fontSize: 20, fontWeight: FontWeight.w700, color: kRed)),
                    ),
                    const SizedBox(height: 4),
                    Text('Spent in ${DateFormat('MMMM').format(today)}',
                         style: const TextStyle(
                           fontSize: 12, fontWeight: FontWeight.w500, color: kMuted)),
                  ]),
                ),
                const SizedBox(width: 16),
                Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                  Text(s.fmt(s.dailyAverage(today)),
                       style: const TextStyle(
                         fontSize: 20, fontWeight: FontWeight.w700, color: kAccent)),
                  const SizedBox(height: 4),
                  Text('Daily avg · ${today.day} days',
                       style: const TextStyle(
                         fontSize: 12, fontWeight: FontWeight.w500, color: kMuted)),
                ]),
              ],
            ),
          ),
          if (keys.isEmpty)
          const Padding(
            padding: EdgeInsets.only(top: 64),
            child: Center(
              child: Text('No transactions yet.\nTap + to add one.',
                              textAlign: TextAlign.center,
                              style: TextStyle(color: kMuted, fontSize: 16))),
          ),
          for (final d in keys) ..._day(context, s, d, days[d]!, today),
        ],
      ),
    );
  }

  List<Widget> _day(BuildContext context, AppState s, DateTime d, List<Txn> list,
                    DateTime today) {
    final label = d == today
      ? 'Today · ${DateFormat('EEE d MMM').format(d)}'
      : DateFormat('EEE d MMM').format(d);
    final total = list.fold(0.0, (a, t) => a + t.amount);
    return [
      Padding(
        padding: const EdgeInsets.fromLTRB(0, 18, 0, 8),
        child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Text(label, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
            decoration: BoxDecoration(color: kAccent, borderRadius: BorderRadius.circular(14)),
            child: Text(s.fmt(total),
                        style: const TextStyle(
                          color: Colors.white, fontSize: 14, fontWeight: FontWeight.w700)),
          ),
        ]),
      ),
      ClipRRect(
        borderRadius: BorderRadius.circular(14),
        child: Column(children: [
          for (var i = 0; i < list.length; i++) ...[
            if (i > 0) const Divider(height: 1, color: Color(0xFFEEEAE2)),
            _row(context, s, list[i]),
          ],
        ]),
      ),
    ];
  }

  Widget _row(BuildContext context, AppState s, Txn t) {
    final tag = s.tagById(t.tagId)!;
    return Dismissible(
      key: ValueKey(t.id),
      direction: DismissDirection.endToStart,
      confirmDismiss: (_) =>
      confirm(context, 'Delete transaction?', 'This cannot be undone.'),
      onDismissed: (_) => s.deleteTxn(t.id),
      background: Container(
        color: kRed,
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        child: const Icon(Icons.delete, color: Colors.white),
      ),
      child: Container(
        height: 52,
        color: Colors.white,
        padding: const EdgeInsets.symmetric(horizontal: 14),
        child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          TagChip(tag),
          Text(s.fmt(t.amount),
               style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
        ]),
      ),
    );
  }
}

class AddTransactionScreen extends StatefulWidget {
  const AddTransactionScreen({super.key});
  @override
  State<AddTransactionScreen> createState() => _AddTransactionState();
}

class _AddTransactionState extends State<AddTransactionScreen> {
  final _amt = TextEditingController();
  int? _tagId;
  DateTime _date = _today();
  String? _err;

  @override
  void dispose() {
    _amt.dispose();
    super.dispose();
  }

  Future<void> _newTag() async {
    final id = await Navigator.push<int>(
      context, MaterialPageRoute(builder: (_) => const AddTagScreen()));
    if (id != null && mounted) setState(() => _tagId = id);
  }

  Future<void> _pickDate() async {
    final d = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100));
    if (d != null) setState(() => _date = d);
  }

  Future<void> _save() async {
    final a = double.tryParse(_amt.text.replaceAll(',', '.'));
    if (a == null || a <= 0) {
      setState(() => _err = 'Enter an amount greater than 0');
      return;
    }
    if (_tagId == null) {
      setState(() => _err = 'Pick a tag');
      return;
    }
    final s = context.read<AppState>();
    final nav = Navigator.of(context);
    await s.addTxn(a, _tagId!, _date);
    nav.pop();
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    return Scaffold(
      appBar: AppBar(title: const Text('Add Transaction')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          fieldLabel('Amount'),
          TextField(
            controller: _amt,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]'))],
            style: const TextStyle(fontSize: 32, fontWeight: FontWeight.w700),
            decoration: InputDecoration(
              prefixText: '${currencies[s.currency]!.symbol} ',
              hintText: '0.00',
              filled: true,
              fillColor: Colors.white,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: Color(0xFFCFCBC3))),
            ),
          ),
          const SizedBox(height: 24),
          fieldLabel('Tag'),
          Wrap(spacing: 10, runSpacing: 12, children: [
            for (final t in s.tags)
            TagChip(t,
                      height: 40,
                      selected: t.id == _tagId,
                      onTap: () => setState(() => _tagId = t.id)),
            GestureDetector(
              onTap: _newTag,
              child: Container(
                height: 40,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: kMuted, width: 1.5),
                ),
                child: const Row(mainAxisSize: MainAxisSize.min, children: [
                  Icon(Icons.add, size: 18, color: kAccent),
                  SizedBox(width: 4),
                  Text('New tag',
                       style: TextStyle(
                         color: kAccent, fontWeight: FontWeight.w600, fontSize: 15)),
                ]),
              ),
            ),
          ]),
          const SizedBox(height: 24),
          fieldLabel('Date'),
          InkWell(
            onTap: _pickDate,
            borderRadius: BorderRadius.circular(12),
            child: Container(
              height: 52,
              padding: const EdgeInsets.symmetric(horizontal: 14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFCFCBC3)),
              ),
              child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                Text(DateFormat('EEE, d MMM y').format(_date),
                     style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w500)),
                const Icon(Icons.calendar_today, size: 20, color: kMuted),
              ]),
            ),
          ),
          if (_err != null)
          Padding(
            padding: const EdgeInsets.only(top: 16),
            child: Text(_err!, style: const TextStyle(color: kRed, fontSize: 14)),
          ),
          const SizedBox(height: 28),
          SizedBox(
            width: double.infinity,
            child: FilledButton(onPressed: _save, child: const Text('Add transaction'))),
        ]),
      ),
    );
  }
}
