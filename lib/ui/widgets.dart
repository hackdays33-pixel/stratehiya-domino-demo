import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'characters.dart';
import 'painters.dart';
import 'theme.dart';
import '../i18n.dart';
import '../util/web_bridge.dart';

class WoodBackground extends StatelessWidget {
  final Widget child;
  const WoodBackground({super.key, required this.child});
  @override
  Widget build(BuildContext context) => Stack(children: [
        Positioned.fill(child: RepaintBoundary(child: CustomPaint(painter: WoodBackgroundPainter()))),
        child,
      ]);
}

class FaceAvatar extends StatelessWidget {
  final Face face;
  final double size;
  final Color ring;
  const FaceAvatar(this.face, {super.key, this.size = 44, this.ring = const Color(0x66E8B95A)});
  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: ring, width: 2),
          boxShadow: const [BoxShadow(color: Color(0x99000000), blurRadius: 8, offset: Offset(0, 3))],
        ),
        child: ClipOval(child: SvgPicture.string(faceSvg(face), width: size, height: size)),
      );
}

/// Обертове золоте кільце навколо активного гравця
class ActiveRing extends StatefulWidget {
  final double size;
  final bool active;
  final Widget child;
  const ActiveRing({super.key, required this.size, required this.active, required this.child});
  @override
  State<ActiveRing> createState() => _ActiveRingState();
}

class _ActiveRingState extends State<ActiveRing> with SingleTickerProviderStateMixin {
  late final AnimationController c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1400));
  @override
  void initState() {
    super.initState();
    if (widget.active) c.repeat();
  }

  @override
  void didUpdateWidget(ActiveRing old) {
    super.didUpdateWidget(old);
    if (widget.active && !c.isAnimating) c.repeat();
    if (!widget.active && c.isAnimating) c.stop();
  }

  @override
  void dispose() {
    c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SizedBox(
        width: widget.size + 12,
        height: widget.size + 12,
        child: Stack(alignment: Alignment.center, children: [
          if (widget.active)
            Container(
              width: widget.size + 12,
              height: widget.size + 12,
              decoration: BoxDecoration(shape: BoxShape.circle, boxShadow: [
                BoxShadow(color: K.gold.withValues(alpha: .45), blurRadius: 16),
              ]),
            ),
          if (widget.active)
            RotationTransition(
              turns: c,
              child: CustomPaint(size: Size.square(widget.size + 10), painter: _RingPainter()),
            ),
          widget.child,
        ]),
      );
}

class _RingPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size s) {
    final r = Offset.zero & s;
    canvas.drawArc(
        r.deflate(2),
        0,
        2 * pi,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3
          ..strokeCap = StrokeCap.round
          ..shader = const SweepGradient(colors: [Color(0x00E8B95A), K.goldLight, K.gold]).createShader(r));
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class SpeechBubble extends StatelessWidget {
  final String text;
  final double maxWidth;
  const SpeechBubble(this.text, {super.key, this.maxWidth = 220});
  @override
  Widget build(BuildContext context) => Container(
        constraints: BoxConstraints(maxWidth: maxWidth),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
        decoration: BoxDecoration(
          gradient: const LinearGradient(colors: [Color(0xFFFFF8EA), Color(0xFFF1E2C2)], begin: Alignment.topCenter, end: Alignment.bottomCenter),
          borderRadius: const BorderRadius.only(
              topLeft: Radius.circular(16), topRight: Radius.circular(16), bottomRight: Radius.circular(16), bottomLeft: Radius.circular(4)),
          border: Border.all(color: K.gold.withValues(alpha: .7)),
          boxShadow: const [BoxShadow(color: Color(0x99000000), blurRadius: 14, offset: Offset(0, 6))],
        ),
        child: Text(text, style: ui(12.5, color: const Color(0xFF3A2410), w: FontWeight.w700, height: 1.3)),
      );
}

class Ramin extends StatelessWidget {
  final double width;
  const Ramin({super.key, this.width = 72});
  @override
  Widget build(BuildContext context) => SvgPicture.string(raminSvg, width: width, height: width * 1.25);
}

/// М'яке світло лампи над столом (легке мерехтіння)
class LampGlow extends StatefulWidget {
  const LampGlow({super.key});
  @override
  State<LampGlow> createState() => _LampGlowState();
}

class _LampGlowState extends State<LampGlow> with SingleTickerProviderStateMixin {
  late final AnimationController c = AnimationController(vsync: this, duration: const Duration(seconds: 4))..repeat(reverse: true);
  @override
  void dispose() {
    c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => IgnorePointer(
        child: AnimatedBuilder(
          animation: c,
          builder: (_, __) => DecoratedBox(
            decoration: BoxDecoration(
              gradient: RadialGradient(
                center: const Alignment(0, -.55),
                radius: 1.0,
                colors: [
                  const Color(0xFFFFC46B).withValues(alpha: .20 + .05 * c.value),
                  const Color(0xFFFFA040).withValues(alpha: .06),
                  const Color(0x00000000),
                ],
                stops: const [0, .45, 1],
              ),
            ),
          ),
        ),
      );
}

class TileBacks extends StatelessWidget {
  final int count;
  final bool vertical;
  final double u;
  const TileBacks(this.count, {super.key, this.vertical = false, this.u = 9});
  @override
  Widget build(BuildContext context) {
    final items = [
      for (var i = 0; i < count; i++)
        Container(
          width: vertical ? 2 * u : u,
          height: vertical ? u : 2 * u,
          margin: const EdgeInsets.all(1),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(2.5),
            gradient: const LinearGradient(colors: [Color(0xFF7E1A2A), Color(0xFF3C0811)], begin: Alignment.topLeft, end: Alignment.bottomRight),
            border: Border.all(color: K.gold.withValues(alpha: .6), width: .8),
            boxShadow: const [BoxShadow(color: Color(0x80000000), blurRadius: 2, offset: Offset(0, 1.5))],
          ),
        )
    ];
    return vertical ? Column(mainAxisSize: MainAxisSize.min, children: items) : Row(mainAxisSize: MainAxisSize.min, children: items);
  }
}

/// Конфеті для переможця
class Confetti extends StatefulWidget {
  const Confetti({super.key});
  @override
  State<Confetti> createState() => _ConfettiState();
}

class _ConfettiState extends State<Confetti> with SingleTickerProviderStateMixin {
  late final AnimationController c = AnimationController(vsync: this, duration: const Duration(seconds: 3))..forward();
  final rnd = Random();
  late final parts = List.generate(70, (i) => (rnd.nextDouble(), rnd.nextDouble() * .5, rnd.nextDouble() * 6, i % 5));
  @override
  void dispose() {
    c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => IgnorePointer(
        child: AnimatedBuilder(animation: c, builder: (_, __) => CustomPaint(size: Size.infinite, painter: _ConfPainter(c.value, parts))),
      );
}

class _ConfPainter extends CustomPainter {
  final double t;
  final List<(double, double, double, int)> parts;
  _ConfPainter(this.t, this.parts);
  static const cols = [K.gold, K.goldLight, Color(0xFFC23446), Color(0xFF2F7F73), Color(0xFFF6EBD3)];
  @override
  void paint(Canvas canvas, Size s) {
    for (final p in parts) {
      final prog = ((t - p.$2) / .7).clamp(0.0, 1.0);
      if (prog <= 0) continue;
      final x = p.$1 * s.width + sin(prog * 6 + p.$3) * 20;
      final y = -10 + prog * (s.height + 20);
      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(prog * 8 + p.$3);
      canvas.drawRect(const Rect.fromLTWH(-4, -6, 8, 12), Paint()..color = cols[p.$4].withValues(alpha: 1 - prog * .3));
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_ConfPainter o) => o.t != t;
}

class NoteBanner extends StatelessWidget {
  final String text;
  const NoteBanner(this.text, {super.key});
  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: K.gold.withValues(alpha: .09),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: K.gold.withValues(alpha: .4)),
        ),
        child: Text(text, style: ui(13, color: const Color(0xFFF5D98F), height: 1.45)),
      );
}

class PageHeader extends StatelessWidget {
  final String title;
  final VoidCallback onBack;
  final Widget? trailing;
  const PageHeader(this.title, {super.key, required this.onBack, this.trailing});
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Row(children: [
          RoundIcon(Icons.arrow_back_ios_new, onTap: onBack),
          const SizedBox(width: 12),
          Expanded(child: GoldText(title, display(26), align: TextAlign.left)),
          if (trailing != null) trailing!,
        ]),
      );
}

class RoundIcon extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  final Key? tapKey;
  const RoundIcon(this.icon, {super.key, required this.onTap, this.tapKey});
  @override
  Widget build(BuildContext context) => GestureDetector(
        key: tapKey,
        onTap: onTap,
        child: Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            gradient: const LinearGradient(colors: [Color(0xFF3A2314), Color(0xFF22140B)], begin: Alignment.topCenter, end: Alignment.bottomCenter),
            border: Border.all(color: K.gold.withValues(alpha: .35)),
          ),
          child: Icon(icon, size: 18, color: K.gold),
        ),
      );
}

class Pill extends StatelessWidget {
  final String text;
  final IconData? icon;
  const Pill(this.text, {super.key, this.icon});
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3.5),
        decoration: BoxDecoration(
          color: const Color(0x33000000),
          borderRadius: BorderRadius.circular(99),
          border: Border.all(color: K.gold.withValues(alpha: .25)),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          if (icon != null) ...[Icon(icon, size: 11, color: K.gold), const SizedBox(width: 4)],
          Text(text, style: ui(11, color: K.muted, w: FontWeight.w700)),
        ]),
      );
}


/// Армуду — грушоподібна склянка бакинського чаю на блюдці
class ArmuduGlass extends StatelessWidget {
  final double size;
  const ArmuduGlass({super.key, this.size = 36});
  @override
  Widget build(BuildContext context) => SizedBox(width: size, height: size * 1.15, child: CustomPaint(painter: _ArmuduPainter()));
}

class _ArmuduPainter extends CustomPainter {
  @override
  void paint(Canvas c, Size s) {
    final w = s.width, h = s.height;
    // блюдце
    c.drawOval(Rect.fromCenter(center: Offset(w / 2, h * .92), width: w * .98, height: h * .14), Paint()..color = const Color(0xFF8E1B2B));
    c.drawOval(Rect.fromCenter(center: Offset(w / 2, h * .9), width: w * .98, height: h * .12),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2
          ..shader = goldGradient.createShader(Offset.zero & s));
    // склянка-груша
    final glass = Path()
      ..moveTo(w * .26, h * .12)
      ..lineTo(w * .74, h * .12)
      ..cubicTo(w * .74, h * .3, w * .56, h * .36, w * .58, h * .48)
      ..cubicTo(w * .6, h * .62, w * .8, h * .66, w * .74, h * .82)
      ..quadraticBezierTo(w * .7, h * .88, w / 2, h * .88)
      ..quadraticBezierTo(w * .3, h * .88, w * .26, h * .82)
      ..cubicTo(w * .2, h * .66, w * .4, h * .62, w * .42, h * .48)
      ..cubicTo(w * .44, h * .36, w * .26, h * .3, w * .26, h * .12)
      ..close();
    final tea = Path()
      ..moveTo(w * .3, h * .24)
      ..lineTo(w * .7, h * .24)
      ..cubicTo(w * .68, h * .33, w * .55, h * .37, w * .57, h * .48)
      ..cubicTo(w * .59, h * .62, w * .78, h * .66, w * .72, h * .81)
      ..quadraticBezierTo(w * .68, h * .86, w / 2, h * .86)
      ..quadraticBezierTo(w * .32, h * .86, w * .28, h * .81)
      ..cubicTo(w * .22, h * .66, w * .41, h * .62, w * .43, h * .48)
      ..cubicTo(w * .45, h * .37, w * .32, h * .33, w * .3, h * .24)
      ..close();
    c.drawPath(glass, Paint()..color = const Color(0x33FFFFFF));
    c.drawPath(
        tea,
        Paint()
          ..shader = const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFFE0582A), Color(0xFF8F1D0E)])
              .createShader(Offset.zero & s));
    c.drawPath(
        glass,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.1
          ..color = const Color(0xCCFFF3D6));
    c.drawLine(Offset(w * .25, h * .12), Offset(w * .75, h * .12),
        Paint()
          ..strokeWidth = 2
          ..shader = goldGradient.createShader(Offset.zero & s));
    // блик і пара
    c.drawLine(Offset(w * .35, h * .3), Offset(w * .4, h * .44), Paint()
      ..strokeWidth = 1.4
      ..color = const Color(0x88FFFFFF));
    final steam = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.1
      ..strokeCap = StrokeCap.round
      ..color = const Color(0x77FFFFFF);
    for (final x in [.42, .58]) {
      c.drawPath(
          Path()
            ..moveTo(w * x, h * .08)
            ..quadraticBezierTo(w * (x - .06), h * .03, w * x, -h * .02),
          steam);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Перемикач мови в один дотик: AZ → RU → UA
class LangPill extends StatelessWidget {
  const LangPill({super.key});
  @override
  Widget build(BuildContext context) => ValueListenableBuilder<String>(
        valueListenable: lang,
        builder: (_, l, __) => GestureDetector(
          onTap: () {
            clickSound();
            cycleLang();
          },
          child: Container(
            height: 34,
            padding: const EdgeInsets.symmetric(horizontal: 4),
            decoration: BoxDecoration(
              color: const Color(0x99000000),
              borderRadius: BorderRadius.circular(99),
              border: Border.all(color: K.gold, width: 1.3),
            ),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              for (final x in langs)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(99),
                    gradient: x == l ? goldGradient : null,
                  ),
                  child: Text(langLabels[x]!, style: ui(10.5, color: x == l ? const Color(0xFF2E1A04) : K.muted, w: FontWeight.w900)),
                ),
            ]),
          ),
        ),
      );
}

class LangSeg extends StatelessWidget {
  const LangSeg({super.key});
  @override
  Widget build(BuildContext context) => ValueListenableBuilder<String>(
        valueListenable: lang,
        builder: (_, l, __) => Seg<String>(
          items: const [('az', 'Azərbaycanca'), ('ru', 'Русский'), ('uk', 'Українська')],
          value: l,
          onChanged: setLang,
        ),
      );
}
