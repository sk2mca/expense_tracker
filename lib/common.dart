import 'package:flutter/material.dart';
import 'data.dart';

const kOrange = Color(0xFFE67E00);
const kBg = Color(0xFFF4F4F4);
const kAccent = Color(0xFF8A4300);
const kInk = Color(0xFF1C1B1A);
const kMuted = Color(0xFF5F5B55);
const kRed = Color(0xFFD32F2F);
const kTrack = Color(0xFFE7E3DB);

ThemeData appTheme() => ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(seedColor: kAccent, primary: kAccent),
      scaffoldBackgroundColor: kBg,
      appBarTheme: const AppBarTheme(
        backgroundColor: kOrange,
        foregroundColor: kInk,
        elevation: 0,
        scrolledUnderElevation: 0,
        titleTextStyle:
            TextStyle(color: kInk, fontSize: 24, fontWeight: FontWeight.w700),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: kAccent,
          foregroundColor: Colors.white,
          minimumSize: const Size(0, 52),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
        ),
      ),
      navigationBarTheme: const NavigationBarThemeData(
        backgroundColor: Colors.white,
        indicatorColor: Color(0xFFFFE0B8),
      ),
    );

BoxDecoration cardBox([double r = 24]) => BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(r),
      boxShadow: const [
        BoxShadow(color: Color(0x14000000), blurRadius: 14, offset: Offset(0, 4))
      ],
    );

Widget fieldLabel(String t) => Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(t,
          style: const TextStyle(
              fontSize: 13, fontWeight: FontWeight.w600, color: kMuted)),
    );

Future<bool> confirm(BuildContext c, String title, String body) async {
  final r = await showDialog<bool>(
    context: c,
    builder: (ctx) => AlertDialog(
      title: Text(title),
      content: Text(body),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
        TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Delete')),
      ],
    ),
  );
  return r ?? false;
}

class TagChip extends StatelessWidget {
  const TagChip(this.tag,
      {super.key, this.height = 32, this.selected = false, this.onTap, this.onDelete});
  final Tag tag;
  final double height;
  final bool selected;
  final VoidCallback? onTap, onDelete;

  @override
  Widget build(BuildContext context) {
    final fg = tag.color.computeLuminance() > 0.5 ? kInk : Colors.white;
    final chip = Container(
      height: height,
      padding: EdgeInsets.only(left: height * .45, right: onDelete == null ? height * .45 : 4),
      decoration: BoxDecoration(
        color: tag.color,
        borderRadius: BorderRadius.circular(height),
        border: selected ? Border.all(color: kAccent, width: 3) : null,
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Text(tag.name,
            style: TextStyle(
                color: fg, fontWeight: FontWeight.w600, fontSize: height >= 40 ? 15 : 14)),
        if (onDelete != null) ...[
          const SizedBox(width: 2),
          Tooltip(
            message: 'Delete ${tag.name}',
            child: InkResponse(
              onTap: onDelete,
              radius: 22,
              child: Padding(
                padding: const EdgeInsets.all(8),
                child: Icon(Icons.close, size: 20, color: fg),
              ),
            ),
          ),
        ],
      ]),
    );
    return onTap == null ? chip : GestureDetector(onTap: onTap, child: chip);
  }
}
