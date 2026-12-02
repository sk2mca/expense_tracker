import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'common.dart';
import 'data.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  Future<void> _addProfile(BuildContext context) async {
    final s = context.read<AppState>();
    final ctrl = TextEditingController();
    String? err;
    final name = await showDialog<String>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => AlertDialog(
          title: const Text('New profile'),
          content: TextField(
            controller: ctrl,
            autofocus: true,
            maxLength: 20,
            decoration: InputDecoration(labelText: 'Profile name', errorText: err),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
            TextButton(
              onPressed: () {
                final n = ctrl.text.trim();
                if (n.isEmpty) {
                  setS(() => err = 'Enter a name');
                } else if (s.profiles.any((p) => p.name.toLowerCase() == n.toLowerCase())) {
                  setS(() => err = 'A profile named "$n" already exists');
                } else {
                  Navigator.pop(ctx, n);
                }
              },
              child: const Text('Create'),
            ),
          ],
        ),
      ),
    );
    if (name != null) await s.addProfile(name);
  }

  Future<void> _deleteProfile(BuildContext context, Profile p) async {
    final s = context.read<AppState>();
    final ok = await confirm(context, 'Delete "${p.name}"?',
                             'All tags and transactions in this profile will be deleted.');
    if (ok) await s.deleteProfile(p.id);
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final codes = currencies.keys.toList();
    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(padding: const EdgeInsets.all(20), children: [
        Container(
          padding: const EdgeInsets.fromLTRB(20, 16, 12, 8),
          decoration: cardBox(),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              const Text('Profiles',
                         style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
              TextButton.icon(
                onPressed: () => _addProfile(context),
                icon: const Icon(Icons.add, size: 18),
                label: const Text('Add profile'),
                style: TextButton.styleFrom(foregroundColor: kAccent),
              ),
            ]),
            for (var i = 0; i < s.profiles.length; i++) ...[
              if (i > 0) const Divider(height: 1, color: Color(0xFFE3DFD7)),
              _profileRow(context, s, s.profiles[i]),
            ],
          ]),
        ),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
          decoration: cardBox(),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('Currency', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
            const SizedBox(height: 6),
            for (var i = 0; i < codes.length; i++) ...[
              if (i > 0) const Divider(height: 1, color: Color(0xFFE3DFD7)),
              _currencyRow(s, codes[i]),
            ],
          ]),
        ),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
          decoration: cardBox(),
          child: Column(children: [
            Image.asset('assets/logo.png', width: 88, height: 88),
            const SizedBox(height: 14),
            const Text('Transaction Manager',
                       style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
            const SizedBox(height: 6),
            const Text('Developed by Suresh Palanisamy',
                       style: TextStyle(fontSize: 14, color: kMuted)),
            const SizedBox(height: 2),
            const Text('Version 1.0.0', style: TextStyle(fontSize: 14, color: kMuted)),
          ]),
        ),
      ]),
    );
  }

  Widget _profileRow(BuildContext context, AppState s, Profile p) {
    final sel = p.id == s.profileId;
    final sub = [if (p.isDefault) 'Default', if (sel) 'Active'].join(' · ');
    return Semantics(
      button: true,
      selected: sel,
      child: InkWell(
        onTap: () => s.selectProfile(p.id),
        child: SizedBox(
          height: 64,
          child: Row(children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: sel ? const Color(0xFFFFF1DC) : const Color(0xFFF1EFE9),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(Icons.person, color: sel ? kAccent : kMuted),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(p.name,
                       overflow: TextOverflow.ellipsis,
                       style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                  if (sub.isNotEmpty)
                  Text(sub, style: const TextStyle(fontSize: 13, color: kMuted)),
                ],
              ),
            ),
            if (!p.isDefault)
            IconButton(
              tooltip: 'Delete ${p.name}',
              icon: const Icon(Icons.delete_outline, color: kRed),
              onPressed: () => _deleteProfile(context, p),
            ),
            Icon(sel ? Icons.radio_button_checked : Icons.radio_button_unchecked,
                 color: sel ? kAccent : const Color(0xFF8A8680)),
            const SizedBox(width: 8),
          ]),
        ),
      ),
    );
  }

  Widget _currencyRow(AppState s, String code) {
    final c = currencies[code]!;
    final sel = s.currency == code;
    return Semantics(
      button: true,
      selected: sel,
      child: InkWell(
        onTap: () => s.setCurrency(code),
        child: SizedBox(
          height: 68,
          child: Row(children: [
            Container(
              width: 44,
              height: 44,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: sel ? const Color(0xFFFFF1DC) : const Color(0xFFF1EFE9),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(c.symbol,
                          style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(c.name, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                  Text(code, style: const TextStyle(fontSize: 13, color: kMuted)),
                ],
              ),
            ),
            Icon(sel ? Icons.radio_button_checked : Icons.radio_button_unchecked,
                 color: sel ? kAccent : const Color(0xFF8A8680)),
          ]),
        ),
      ),
    );
  }
}
