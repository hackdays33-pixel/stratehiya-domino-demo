import 'package:flutter/material.dart';
import '../i18n.dart';
import 'package:google_fonts/google_fonts.dart';

/// Палітра «нічної чайхани»
class K {
  static const wood0 = Color(0xFF120A06);
  static const wood1 = Color(0xFF1E120B);
  static const wood2 = Color(0xFF2E1B10);
  static const wood3 = Color(0xFF4A2C18);
  static const gold = Color(0xFFE8B95A);
  static const gold2 = Color(0xFFC98E2E);
  static const goldLight = Color(0xFFFFE3A3);
  static const ivory = Color(0xFFF6EBD3);
  static const ink = Color(0xFFF3E6CF);
  static const muted = Color(0xFFB79C7C);
  static const carpet = Color(0xFF6A1420);
  static const carpetDeep = Color(0xFF3E0A12);
  static const indigo = Color(0xFF1B2747);
  static const teal = Color(0xFF2F7F73);
  static const ok = Color(0xFF7FD6A2);
  static const danger = Color(0xFFFF8A7A);
}

TextStyle display(double size, {Color color = K.gold, FontWeight w = FontWeight.w700, double? height, double ls = 0}) =>
    GoogleFonts.playfairDisplay(
        fontSize: size, color: color, fontWeight: w, height: height, letterSpacing: ls, fontFeatures: const [FontFeature.liningFigures()]);

TextStyle ui(double size, {Color color = K.ink, FontWeight w = FontWeight.w600, double? height, double ls = 0}) =>
    GoogleFonts.manrope(fontSize: size, color: color, fontWeight: w, height: height, letterSpacing: ls);

const goldGradient = LinearGradient(
  begin: Alignment.topCenter,
  end: Alignment.bottomCenter,
  colors: [Color(0xFFFFEDB8), Color(0xFFE8B95A), Color(0xFFB07722)],
);

BoxDecoration woodPanel({double radius = 18, bool strong = false}) => BoxDecoration(
      borderRadius: BorderRadius.circular(radius),
      gradient: const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xF02A170D), Color(0xF01A0E08)],
      ),
      border: Border.all(color: K.gold.withValues(alpha: strong ? .55 : .28), width: 1),
      boxShadow: const [BoxShadow(color: Color(0x99000000), blurRadius: 24, offset: Offset(0, 10))],
    );

class GoldText extends StatelessWidget {
  final String text;
  final TextStyle style;
  final TextAlign align;
  const GoldText(this.text, this.style, {super.key, this.align = TextAlign.center});
  @override
  Widget build(BuildContext context) => ShaderMask(
        shaderCallback: (r) => goldGradient.createShader(r),
        blendMode: BlendMode.srcIn,
        child: Text(text, style: style.copyWith(color: Colors.white), textAlign: align),
      );
}

/// Кнопка: золота (primary) або дерев'яна (secondary)
class TeaButton extends StatefulWidget {
  final String label;
  final VoidCallback? onTap;
  final bool primary;
  final bool big;
  final bool small;
  final IconData? icon;
  final Widget? trailing;
  const TeaButton(this.label,
      {super.key, this.onTap, this.primary = false, this.big = false, this.small = false, this.icon, this.trailing});
  @override
  State<TeaButton> createState() => _TeaButtonState();
}

class _TeaButtonState extends State<TeaButton> {
  bool down = false;
  @override
  Widget build(BuildContext context) {
    final enabled = widget.onTap != null;
    final h = widget.big ? 58.0 : widget.small ? 36.0 : 48.0;
    final fs = widget.big ? 18.0 : widget.small ? 13.0 : 15.0;
    return GestureDetector(
      onTapDown: enabled ? (_) => setState(() => down = true) : null,
      onTapUp: enabled ? (_) => setState(() => down = false) : null,
      onTapCancel: () => setState(() => down = false),
      onTap: widget.onTap,
      child: AnimatedScale(
        scale: down ? .96 : 1,
        duration: const Duration(milliseconds: 90),
        child: Opacity(
          opacity: enabled ? 1 : .45,
          child: Container(
            height: h,
            padding: EdgeInsets.symmetric(horizontal: widget.small ? 12 : 18),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(widget.big ? 16 : 13),
              gradient: widget.primary
                  ? const LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [Color(0xFFFFE29A), Color(0xFFE2A845), Color(0xFFB9781F)])
                  : const LinearGradient(
                      begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFF3A2314), Color(0xFF24150C)]),
              border: Border.all(color: widget.primary ? const Color(0xFFFFF0C4) : K.gold.withValues(alpha: .35), width: 1),
              boxShadow: [
                if (widget.primary && enabled) BoxShadow(color: K.gold.withValues(alpha: .35), blurRadius: 18, offset: const Offset(0, 6)),
                const BoxShadow(color: Color(0x80000000), blurRadius: 8, offset: Offset(0, 3)),
              ],
            ),
            child: Row(mainAxisSize: MainAxisSize.min, mainAxisAlignment: MainAxisAlignment.center, children: [
              if (widget.icon != null) ...[
                Icon(widget.icon, size: fs + 3, color: widget.primary ? const Color(0xFF3A2206) : K.gold),
                const SizedBox(width: 7),
              ],
              Flexible(
                child: Text(widget.label,
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    style: ui(fs, w: FontWeight.w800, color: widget.primary ? const Color(0xFF2E1A04) : K.ink)),
              ),
              if (widget.trailing != null) ...[const SizedBox(width: 6), widget.trailing!],
            ]),
          ),
        ),
      ),
    );
  }
}

/// Сегментований перемикач
class Seg<T> extends StatelessWidget {
  final List<(T, String)> items;
  final T value;
  final ValueChanged<T> onChanged;
  final bool small;
  const Seg({super.key, required this.items, required this.value, required this.onChanged, this.small = false});
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: const Color(0x66000000),
        borderRadius: BorderRadius.circular(13),
        border: Border.all(color: K.gold.withValues(alpha: .18)),
      ),
      child: Row(children: [
        for (final it in items)
          Expanded(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => onChanged(it.$1),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                height: small ? 34 : 40,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(10),
                  gradient: it.$1 == value
                      ? const LinearGradient(
                          begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFF7A2230), Color(0xFF4E0F1B)])
                      : null,
                  border: it.$1 == value ? Border.all(color: K.gold.withValues(alpha: .6)) : null,
                  boxShadow: it.$1 == value ? const [BoxShadow(color: Color(0x80000000), blurRadius: 6, offset: Offset(0, 2))] : null,
                ),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: Text(it.$2,
                        style: ui(small ? 13 : 14,
                            w: FontWeight.w700, color: it.$1 == value ? K.goldLight : K.muted)),
                  ),
                ),
              ),
            ),
          ),
      ]),
    );
  }
}

class FieldLabel extends StatelessWidget {
  final String text;
  final Widget? tag;
  const FieldLabel(this.text, {super.key, this.tag});
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 14, bottom: 7),
        child: Wrap(crossAxisAlignment: WrapCrossAlignment.center, spacing: 6, runSpacing: 4, children: [
          Text(text.toUpperCase(), style: ui(11.5, color: K.muted, w: FontWeight.w800, ls: 1.1)),
          if (tag != null) tag!,
        ]),
      );
}

class CfgTag extends StatelessWidget {
  final String text;
  const CfgTag([this.text = 'налаштовується', Key? key]) : super(key: key);
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1.5),
        decoration: BoxDecoration(
          color: K.gold.withValues(alpha: .12),
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: K.gold.withValues(alpha: .45)),
        ),
        child: Text(text, style: ui(9.5, color: K.gold, w: FontWeight.w800)),
      );
}

class DemoBadge extends StatelessWidget {
  final bool small;
  const DemoBadge({super.key, this.small = false});
  @override
  Widget build(BuildContext context) => IgnorePointer(
        child: Container(
          padding: EdgeInsets.symmetric(horizontal: small ? 7 : 10, vertical: small ? 3 : 5),
          decoration: BoxDecoration(
            color: const Color(0xB3000000),
            borderRadius: BorderRadius.circular(99),
            border: Border.all(color: K.gold.withValues(alpha: .6)),
          ),
          child: Text(tr('demoBadge'), style: ui(small ? 8.5 : 10.5, color: K.gold, w: FontWeight.w800, ls: .8)),
        ),
      );
}

class TeaToggle extends StatelessWidget {
  final bool value;
  final ValueChanged<bool> onChanged;
  final Widget label;
  const TeaToggle({super.key, required this.value, required this.onChanged, required this.label});
  @override
  Widget build(BuildContext context) => GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => onChanged(!value),
        child: Padding(
          padding: const EdgeInsets.only(top: 14),
          child: Row(children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              width: 44,
              height: 25,
              padding: const EdgeInsets.all(3),
              alignment: value ? Alignment.centerRight : Alignment.centerLeft,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(99),
                color: value ? const Color(0xFF7A2230) : const Color(0x33FFFFFF),
                border: Border.all(color: K.gold.withValues(alpha: value ? .7 : .2)),
              ),
              child: Container(
                width: 18,
                height: 18,
                decoration: const BoxDecoration(shape: BoxShape.circle, gradient: goldGradient),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(child: label),
          ]),
        ),
      );
}
