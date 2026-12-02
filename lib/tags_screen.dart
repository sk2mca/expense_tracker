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

class TagsScreen extends StatelessWidget {
  const TagsScreen({super.key});

  Future<void> _delete(BuildContext context, Tag t) async {
    final s = context.read<AppState>();
    final ok = await confirm(context, 'Delete "${t.name}"?',
                             'Transactions that use this tag will be deleted too.');
    if (ok) await s.deleteTag(t.id);
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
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
              onPressed: () => Navigator.push(
                context, MaterialPageRoute(builder: (_) => const AddTagScreen())),
            ),
          ),
        ],
      ),
      body: s.tags.isEmpty
      ? const Center(
        child: Text('No tags yet.\nTap "Add Tag" to create one.',
                          textAlign: TextAlign.center, style: TextStyle(color: kMuted, fontSize: 16)))
      : SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Wrap(spacing: 10, runSpacing: 12, children: [
          for (final t in s.tags)
          TagChip(t, height: 44, onDelete: () => _delete(context, t)),
        ]),
      ),
    );
  }
}

class AddTagScreen extends StatefulWidget {
  const AddTagScreen({super.key});
  @override
  State<AddTagScreen> createState() => _AddTagState();
}

class _AddTagState extends State<AddTagScreen> {
  final _name = TextEditingController();
  final _hex = TextEditingController();
  late Color _color;
  String? _hexErr, _err;

  static String _toHex(Color c) =>
    '#${(c.toARGB32() & 0xFFFFFF).toRadixString(16).padLeft(6, '0').toUpperCase()}';

  Set<int> get _used =>
    context.read<AppState>().tags.map((t) => t.color.toARGB32()).toSet();

  @override
  void initState() {
    super.initState();
    final used = context.read<AppState>().tags.map((t) => t.color.toARGB32()).toSet();
    _color = kPalette.expand((r) => r).firstWhere(
      (c) => !used.contains(c.toARGB32()),
      orElse: () => kPalette[2][7]);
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

  Future<void> _create() async {
    final s = context.read<AppState>();
    final name = _name.text.trim();
    String? err;
    if (name.isEmpty) {
      err = 'Enter a tag name';
    } else if (s.tags.any((t) => t.name.toLowerCase() == name.toLowerCase())) {
      err = 'A tag named "$name" already exists';
    } else if (_hexErr != null) {
      err = _hexErr;
    } else if (_used.contains(_color.toARGB32())) {
      err = 'That colour is already used by another tag';
    }
    if (err != null) {
      setState(() => _err = err);
      return;
    }
    final nav = Navigator.of(context);
    final id = await s.addTag(name, _color);
    nav.pop(id);
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final used = s.tags.map((t) => t.color.toARGB32()).toSet();
    final name = _name.text.trim();
    final fg = _color.computeLuminance() > 0.5 ? kInk : Colors.white;
    return Scaffold(
      appBar: AppBar(title: const Text('Add Tag')),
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
              _swatch(c, used.contains(c.toARGB32()), c.toARGB32() == _color.toARGB32(), fg),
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
            for (final t in s.tags) TagChip(t, height: 28),
          ]),
          if (_err != null)
          Padding(
            padding: const EdgeInsets.only(top: 16),
            child: Text(_err!, style: const TextStyle(color: kRed, fontSize: 14)),
          ),
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            child: FilledButton(onPressed: _create, child: const Text('Create tag'))),
        ]),
      ),
    );
  }

  Widget _swatch(Color c, bool used, bool selected, Color fg) => Semantics(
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
          child: selected
          ? Icon(Icons.check, size: 18, color: c.computeLuminance() > 0.5 ? kInk : Colors.white)
          : null,
        ),
          ),
        ),
  );
}
