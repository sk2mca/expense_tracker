import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'common.dart';
import 'data.dart';

const kPalette = <List<Color>>[
  [Color(0xFFFCA5A5), Color(0xFFFDBA74), Color(0xFFFCD34D), Color(0xFF86EFAC), Color(0xFF5EEAD4), Color(0xFF93C5FD), Color(0xFFC4B5FD), Color(0xFFF9A8D4)],
  [Color(0xFFEF4444), Color(0xFFF97316), Color(0xFFF59E0B), Color(0xFF22C55E), Color(0xFF14B8A6), Color(0xFF3B82F6), Color(0xFF8B5CF6), Color(0xFFEC4899)],
  [Color(0xFFB91C1C), Color(0xFFC2410C), Color(0xFFB45309), Color(0xFF15803D), Color(0xFF0F766E), Color(0xFF1D4ED8), Color(0xFF6D28D9), Color(0xFFBE185D)],
  [Color(0xFF7F1D1D), Color(0xFF7C2D12), Color(0xFF78350F), Color(0xFF14532D), Color(0xFF134E4A), Color(0xFF1E3A8A), Color(0xFF4C1D95), Color(0xFF831843)],
];

class TagsScreen extends StatefulWidget {
  const TagsScreen({super.key});
  @override
  State<TagsScreen> createState() => _TagsState();
}

class _TagsState extends State<TagsScreen> {
  final _q = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _q.dispose();
    super.dispose();
  }

  void _addTag() => Navigator.push(
    context, MaterialPageRoute(builder: (_) => const AddTagScreen()));

  void _openSheet(Tag t) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
      builder: (sheetCtx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: const Color(0xFFCFCBC3), borderRadius: BorderRadius.circular(2)),
              ),
            ),
            const SizedBox(height: 16),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10),
              child: TagChip(t, height: 40),
            ),
            const SizedBox(height: 10),
            _action(Icons.edit_outlined, 'Edit tag', 'Rename or change colour', kInk, () {
  Navigator.pop(sheetCtx);
  Navigator.push(
    context, MaterialPageRoute(builder: (_) => AddTagScreen(tag: t)));
}),
            _action(Icons.delete_outline, 'Delete tag', 'Also removes its transactions', kRed, () {
  Navigator.pop(sheetCtx);
  _delete(t);
}),
          ]),
        ),
      ),
    );
  }

  Widget _action(IconData icon, String title, String sub, Color color, VoidCallback onTap) =>
    InkWell(
    borderRadius: BorderRadius.circular(14),
    onTap: onTap,
    child: Container(
      height: 64,
      padding: const EdgeInsets.symmetric(horizontal: 10),
      child: Row(children: [
        Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: const Color(0xFFF1EFE9), borderRadius: BorderRadius.circular(12)),
          child: Icon(icon, color: color),
        ),
        const SizedBox(width: 14),
        Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title,
                     style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: color)),
            Text(sub, style: const TextStyle(fontSize: 13, color: kMuted)),
          ],
        ),
      ]),
    ),
  );

  Future<void> _delete(Tag t) async {
    final s = context.read<AppState>();
    final n = s.txnCountForTag(t.id);
    final body = n == 0
      ? 'No transactions use this tag.'
      : '$n ${n == 1 ? 'transaction uses' : 'transactions use'} this tag. '
  '${n == 1 ? 'It' : 'They'} will be deleted too, and this can\u2019t be undone.';
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
        title: Text('Delete \u201C${t.name}\u201D?'),
        content: Text(body),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            style: TextButton.styleFrom(foregroundColor: kAccent),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: FilledButton.styleFrom(
              backgroundColor: kRed, minimumSize: const Size(0, 44)),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (ok == true) await s.deleteTag(t.id);
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final q = _query.toLowerCase();
    final shown = s.tags.where((t) => t.name.toLowerCase().contains(q)).toList();
    return Scaffold(
      appBar: AppBar(
        title: const Text('Tags'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: FilledButton.icon(
              style: FilledButton.styleFrom(minimumSize: const Size(0, 44)),
              icon: const Icon(Icons.add, size: 18),
              label: const Text('Add Tag'),
              onPressed: _addTag,
            ),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
        children: [
          TextField(
            controller: _q,
            onChanged: (v) => setState(() => _query = v.trim()),
            decoration: InputDecoration(
              hintText: 'Search tags',
              prefixIcon: const Icon(Icons.search),
              suffixIcon: _query.isEmpty
              ? null
              : IconButton(
                tooltip: 'Clear search',
                icon: const Icon(Icons.close),
                onPressed: () {
                  _q.clear();
                  setState(() => _query = '');
                },
              ),
              filled: true,
              fillColor: Colors.white,
              contentPadding: const EdgeInsets.symmetric(vertical: 14),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: const BorderSide(color: Color(0xFFCFCBC3))),
            ),
          ),
          const SizedBox(height: 10),
          const Text('Tap a tag to edit or delete it',
                     style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: kMuted)),
          const SizedBox(height: 14),
          if (s.tags.isEmpty)
          const Padding(
            padding: EdgeInsets.only(bottom: 12),
            child: Text('No tags yet. Create your first tag.',
                          style: TextStyle(fontSize: 16, color: kMuted)),
          )
          else if (shown.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 24),
            child: Center(
              child: Text('No tags match \u201C$_query\u201D',
                            style: const TextStyle(fontSize: 16, color: kMuted)),
            ),
          ),
          Wrap(spacing: 10, runSpacing: 12, children: [
            for (final t in shown)
            Semantics(
              button: true,
              label: '${t.name}. Edit or delete',
              excludeSemantics: true,
              child: TagChip(t, height: 44, onTap: () => _openSheet(t)),
            ),
            if (_query.isEmpty)
            GestureDetector(
              onTap: _addTag,
              child: Container(
                height: 44,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(22),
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
        ],
      ),
    );
  }
}

/// Create a tag, or edit one when [tag] is given.
class AddTagScreen extends StatefulWidget {
  const AddTagScreen({super.key, this.tag});
  final Tag? tag;
  @override
  State<AddTagScreen> createState() => _AddTagState();
}

class _AddTagState extends State<AddTagScreen> {
  final _name = TextEditingController();
  final _hex = TextEditingController();
  late Color _color;
  String? _hexErr, _err;

  bool get _editing => widget.tag != null;

  static String _toHex(Color c) =>
    '#${(c.toARGB32() & 0xFFFFFF).toRadixString(16).padLeft(6, '0').toUpperCase()}';

  /// Colours taken by the other tags (the tag being edited keeps its own colour available).
  Set<int> _usedBy(AppState s) => s.tags
    .where((t) => t.id != widget.tag?.id)
    .map((t) => t.color.toARGB32())
    .toSet();

  @override
  void initState() {
    super.initState();
    final s = context.read<AppState>();
    if (_editing) {
      _name.text = widget.tag!.name;
      _color = widget.tag!.color;
    } else {
      final used = _usedBy(s);
      _color = kPalette.expand((r) => r).firstWhere(
        (c) => !used.contains(c.toARGB32()),
        orElse: () => kPalette[2][7]);
    }
    _hex.text = _toHex(_color);
  }

  @override
  void dispose() {
    _name.dispose();
    _hex.dispose();
    super.dispose();
  }

  void _set(Color c, {bool syncHex = true}) {
    setState(() {
      _color = c;
      _hexErr = null;
      _err = null;
    });
    if (syncHex) _hex.text = _toHex(c);
  }

  void _onHex(String v) {
    final h = v.replaceFirst('#', '');
    final n = h.length == 6 ? int.tryParse(h, radix: 16) : null;
    if (n == null) {
      setState(() => _hexErr = 'Use 6 hex digits, e.g. #BE185D');
      return;
    }
    _set(Color(0xFF000000 | n), syncHex: false);
  }

  Future<void> _save() async {
    final s = context.read<AppState>();
    final name = _name.text.trim();
    final others = s.tags.where((t) => t.id != widget.tag?.id);
    String? err;
    if (name.isEmpty) {
      err = 'Enter a tag name';
    } else if (others.any((t) => t.name.toLowerCase() == name.toLowerCase())) {
      err = 'A tag named "$name" already exists';
    } else if (_hexErr != null) {
      err = _hexErr;
    } else if (_usedBy(s).contains(_color.toARGB32())) {
      err = 'That colour is already used by another tag';
    }
    if (err != null) {
      setState(() => _err = err);
      return;
    }
    final nav = Navigator.of(context);
    if (_editing) {
      await s.updateTag(widget.tag!.id, name, _color);
      nav.pop(widget.tag!.id);
    } else {
      final id = await s.addTag(name, _color);
      nav.pop(id);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final used = _usedBy(s);
    final name = _name.text.trim();
    return Scaffold(
      appBar: AppBar(title: Text(_editing ? 'Edit Tag' : 'Add Tag')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          fieldLabel('Preview'),
          Container(
            height: 72,
            alignment: Alignment.center,
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
            child: TagChip(Tag(0, name.isEmpty ? 'Tag name' : name, _color), height: 40),
          ),
          const SizedBox(height: 16),
          fieldLabel('Tag name'),
          TextField(
            controller: _name,
            maxLength: 20,
            onChanged: (_) => setState(() => _err = null),
            decoration: InputDecoration(
              counterText: '',
              filled: true,
              fillColor: Colors.white,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: Color(0xFFCFCBC3))),
            ),
          ),
          const SizedBox(height: 16),
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            fieldLabel('Colour'),
            const Padding(
              padding: EdgeInsets.only(bottom: 8),
              child: Text('Dimmed colours are in use',
                          style: TextStyle(fontSize: 12, color: kMuted)),
            ),
          ]),
          GridView.count(
            crossAxisCount: 8,
            mainAxisSpacing: 6,
            crossAxisSpacing: 6,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            children: [
              for (final c in kPalette.expand((r) => r))
              _swatch(c, used.contains(c.toARGB32()), c.toARGB32() == _color.toARGB32()),
            ],
          ),
          const SizedBox(height: 12),
          Stack(alignment: Alignment.center, children: [
            Container(
              height: 14,
              margin: const EdgeInsets.symmetric(horizontal: 10),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(7),
                gradient: const LinearGradient(colors: [
                  Color(0xFFFF0000), Color(0xFFFFFF00), Color(0xFF00FF00),
                  Color(0xFF00FFFF), Color(0xFF0000FF), Color(0xFFFF00FF), Color(0xFFFF0000),
                ]),
              ),
            ),
            SliderTheme(
              data: SliderTheme.of(context).copyWith(
                trackHeight: 14,
                activeTrackColor: Colors.transparent,
                inactiveTrackColor: Colors.transparent,
                thumbColor: _color,
              ),
              child: Slider(
                min: 0,
                max: 360,
                semanticFormatterCallback: (v) => 'Hue ${v.round()} degrees',
                value: HSVColor.fromColor(_color).hue.clamp(0.0, 360.0),
                onChanged: (h) => _set(HSVColor.fromAHSV(1, h, .8, .7).toColor()),
              ),
            ),
          ]),
          const SizedBox(height: 8),
          Row(children: [
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(color: _color, borderRadius: BorderRadius.circular(12)),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: TextField(
                controller: _hex,
                onChanged: _onHex,
                textCapitalization: TextCapitalization.characters,
                style: const TextStyle(fontFamily: 'monospace', fontSize: 16),
                decoration: InputDecoration(
                  labelText: 'Hex',
                  errorText: _hexErr,
                  filled: true,
                  fillColor: Colors.white,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: Color(0xFFCFCBC3))),
                ),
              ),
            ),
          ]),
          const SizedBox(height: 16),
          fieldLabel('Existing tags'),
          Wrap(spacing: 6, runSpacing: 6, children: [
            for (final t in s.tags.where((t) => t.id != widget.tag?.id)) TagChip(t, height: 28),
          ]),
          if (_err != null)
          Padding(
            padding: const EdgeInsets.only(top: 16),
            child: Text(_err!, style: const TextStyle(color: kRed, fontSize: 14)),
          ),
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: _save, child: Text(_editing ? 'Save tag' : 'Create tag'))),
        ]),
      ),
    );
  }

  Widget _swatch(Color c, bool used, bool selected) => Semantics(
    button: true,
    enabled: !used,
    selected: selected,
    label: used ? 'Colour ${_toHex(c)} (in use)' : 'Colour ${_toHex(c)}',
    child: GestureDetector(
      onTap: used ? null : () => _set(c),
      child: Opacity(
        opacity: used ? .28 : 1,
        child: Container(
          decoration: BoxDecoration(
            color: c,
            borderRadius: BorderRadius.circular(10),
            border: selected ? Border.all(color: kAccent, width: 3) : null,
          ),
          child: selected ? Icon(Icons.check, size: 18, color: onColor(c)) : null,
        ),
      ),
    ),
  );
}
