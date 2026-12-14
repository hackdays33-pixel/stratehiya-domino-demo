import 'dart:math';
import 'package:flutter/material.dart';
import 'theme.dart';

const _pipPos = <int, List<int>>{
  0: [],
  1: [4],
  2: [0, 8],
  3: [0, 4, 8],
  4: [0, 2, 6, 8],
  5: [0, 2, 4, 6, 8],
  6: [0, 2, 3, 5, 6, 8],
};

/// Малює кістку у вертикальній орієнтації: (0,0)–(u,2u). [angle] — поворот, який
/// застосує викликач (для правильного напрямку тіні й товщини).
void paintTile(Canvas c, double u, int top, int bottom,
    {double angle = 0, bool faceUp = true, double glow = 0, Color glowColor = K.gold, bool soft = false}) {
  final rect = Rect.fromLTWH(0, 0, u, 2 * u);
  final r = Radius.circular(u * .17);
  final rr = RRect.fromRectAndRadius(rect, r);
  // напрямок «вниз» у глобальних координатах, переведений у локальні
  Offset down(double d) => Offset(d * sin(angle), d * cos(angle));

  if (glow > 0) {
    c.drawRRect(
        rr.inflate(u * .14),
        Paint()
          ..color = glowColor.withValues(alpha: (.85 * glow).clamp(0, 1))
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, u * .22));
  }
  // тінь
  if (soft) {
    c.drawRRect(
        rr.shift(down(u * .16)),
        Paint()
          ..color = const Color(0x8C000000)
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, u * .14));
  } else {
    c.drawRRect(rr.shift(down(u * .2)).inflate(u * .03), Paint()..color = const Color(0x2E000000));
    c.drawRRect(rr.shift(down(u * .14)), Paint()..color = const Color(0x47000000));
  }
  // товщина (бокова грань)
  c.drawRRect(rr.shift(down(u * .085)), Paint()..color = faceUp ? const Color(0xFFA88B5C) : const Color(0xFF1E1007));
  c.drawRRect(rr.shift(down(u * .045)), Paint()..color = faceUp ? const Color(0xFFCDB385) : const Color(0xFF2E1A0C));

  if (!faceUp) {
    paintWoodBack(c, rect, rr, u);
    return;
  }
  // лицьова сторона: слонова кістка
  c.drawRRect(
      rr,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment(-1, -1),
          end: Alignment(1, 1),
          colors: [Color(0xFFFFFBF1), Color(0xFFF5EAD0), Color(0xFFE6D4AE)],
          stops: [0, .55, 1],
        ).createShader(rect));
  // фаска
  c.drawRRect(
      rr.deflate(u * .03),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = u * .045
        ..shader = const LinearGradient(
          begin: Alignment(-1, -1),
          end: Alignment(1, 1),
          colors: [Color(0xE6FFFFFF), Color(0x00FFFFFF), Color(0x55704A1C)],
          stops: [0, .5, 1],
        ).createShader(rect));
  // розділювач
  c.drawLine(Offset(u * .16, u), Offset(u * .84, u),
      Paint()
        ..color = const Color(0x995A3A1A)
        ..strokeWidth = u * .045
        ..strokeCap = StrokeCap.round);
  c.drawLine(Offset(u * .16, u + u * .035), Offset(u * .84, u + u * .035),
      Paint()
        ..color = const Color(0x99FFFFFF)
        ..strokeWidth = u * .02);
  c.drawCircle(
      Offset(u / 2, u),
      u * .085,
      Paint()
        ..shader = const RadialGradient(colors: [Color(0xFFFFE9A8), Color(0xFFC08A2C), Color(0xFF7A5014)])
            .createShader(Rect.fromCircle(center: Offset(u / 2, u), radius: u * .085)));
  final dbl = top == bottom;
  _pips(c, u, 0, top, dbl);
  _pips(c, u, u, bottom, dbl);
  // Roker 1:0 — the star tile
  if ((top == 1 && bottom == 0) || (top == 0 && bottom == 1)) {
    final sc = Offset(u / 2, top == 0 ? u * .5 : u * 1.5);
    final star = starPath(sc, u * .3, u * .13, 5);
    c.drawPath(star.shift(Offset(0, u * .03)), Paint()..color = const Color(0x66000000));
    c.drawPath(
        star,
        Paint()
          ..shader = const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFFFFE9A8), Color(0xFFE2A845), Color(0xFF9A6416)])
              .createShader(Rect.fromCircle(center: sc, radius: u * .3)));
  }
}

void _pips(Canvas c, double u, double y0, int v, bool dbl) {
  final pr = u * .092;
  for (final p in _pipPos[v]!) {
    final col = p % 3, row = p ~/ 3;
    final cx = u * (.26 + col * .24), cy = y0 + u * (.26 + row * .24);
    final o = Offset(cx, cy);
    c.drawCircle(o.translate(0, pr * .28), pr, Paint()..color = const Color(0xAAFFFFFF));
    c.drawCircle(
        o,
        pr,
        Paint()
          ..shader = RadialGradient(
            center: const Alignment(-.35, -.35),
            colors: dbl ? const [Color(0xFFC23446), Color(0xFF5E0A17)] : const [Color(0xFF4A3A30), Color(0xFF0D0705)],
          ).createShader(Rect.fromCircle(center: o, radius: pr)));
  }
}

/// Кістка як Flutter-віджет (рука, підсумки раунду)
class TileWidget extends StatelessWidget {
  final int top, bottom;
  final double u;
  final bool faceUp;
  final double glow;
  final Color glowColor;
  final bool horizontal;
  const TileWidget(this.top, this.bottom,
      {super.key, required this.u, this.faceUp = true, this.glow = 0, this.glowColor = K.gold, this.horizontal = false});
  @override
  Widget build(BuildContext context) {
    final w = horizontal ? 2 * u : u, h = horizontal ? u : 2 * u;
    return SizedBox(
      width: w,
      height: h + u * .2,
      child: CustomPaint(painter: _TilePainter(top, bottom, u, faceUp, glow, glowColor, horizontal)),
    );
  }
}

class _TilePainter extends CustomPainter {
  final int top, bottom;
  final double u, glow;
  final bool faceUp, horizontal;
  final Color glowColor;
  _TilePainter(this.top, this.bottom, this.u, this.faceUp, this.glow, this.glowColor, this.horizontal);
  @override
  void paint(Canvas canvas, Size size) {
    if (horizontal) {
      canvas.save();
      canvas.translate(0, u);
      canvas.rotate(-pi / 2);
      paintTile(canvas, u, top, bottom, angle: -pi / 2, faceUp: faceUp, glow: glow, glowColor: glowColor, soft: true);
      canvas.restore();
    } else {
      paintTile(canvas, u, top, bottom, faceUp: faceUp, glow: glow, glowColor: glowColor, soft: true);
    }
  }

  @override
  bool shouldRepaint(_TilePainter o) =>
      o.top != top || o.bottom != bottom || o.u != u || o.glow != glow || o.faceUp != faceUp || o.glowColor != glowColor;
}

/// Тло: темне різьблене дерево з орнаментом
class WoodBackgroundPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRect(
        rect,
        Paint()
          ..shader = const RadialGradient(
            center: Alignment(0, -.7),
            radius: 1.3,
            colors: [Color(0xFF3A2213), Color(0xFF1E110A), Color(0xFF0C0604)],
            stops: [0, .5, 1],
          ).createShader(rect));
    final rnd = Random(7);
    final grain = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    for (var i = 0; i < 70; i++) {
      final y = rnd.nextDouble() * size.height;
      final amp = 2 + rnd.nextDouble() * 6;
      final ph = rnd.nextDouble() * 6;
      final path = Path()..moveTo(0, y);
      for (double x = 0; x <= size.width; x += 12) {
        path.lineTo(x, y + sin(x / 60 + ph) * amp);
      }
      grain.color = (rnd.nextBool() ? const Color(0xFF000000) : const Color(0xFF6B3F22)).withValues(alpha: .10 + rnd.nextDouble() * .08);
      canvas.drawPath(path, grain);
    }
    // гіріх-орнамент: восьмикутні зірки
    final orn = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = K.gold.withValues(alpha: .055);
    const step = 74.0;
    for (double y = 0; y < size.height + step; y += step) {
      for (double x = (y ~/ step).isOdd ? step / 2 : 0; x < size.width + step; x += step) {
        canvas.drawPath(starPath(Offset(x, y), 22, 13, 8), orn);
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

Path starPath(Offset c, double r1, double r2, int n, {double rot = 0}) {
  final p = Path();
  for (var i = 0; i < n * 2; i++) {
    final r = i.isEven ? r1 : r2;
    final a = rot + i * pi / n - pi / 2;
    final pt = c + Offset(cos(a) * r, sin(a) * r);
    if (i == 0) {
      p.moveTo(pt.dx, pt.dy);
    } else {
      p.lineTo(pt.dx, pt.dy);
    }
  }
  return p..close();
}

/// Східний килим на столі
class CarpetPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final rect = Offset.zero & size;
    canvas.drawRect(
        rect,
        Paint()
          ..shader = const RadialGradient(
            radius: .95,
            colors: [Color(0xFF8E1F2E), Color(0xFF6A1420), Color(0xFF420A13)],
            stops: [0, .55, 1],
          ).createShader(rect));
    final b = min(w, h) * .075;
    // зовнішня облямівка (індиго)
    final outer = Path()
      ..addRect(rect)
      ..addRect(rect.deflate(b))
      ..fillType = PathFillType.evenOdd;
    canvas.drawPath(outer, Paint()..color = const Color(0xFF1A2444));
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..color = K.gold.withValues(alpha: .75)
      ..strokeWidth = 1.4;
    canvas.drawRect(rect.deflate(b * .18), line);
    canvas.drawRect(rect.deflate(b * .92), line);
    // ромби в облямівці
    final dPaint = Paint()..color = const Color(0xFFD9A54A);
    final dPaint2 = Paint()..color = const Color(0xFFEEDFC0);
    final mid = b * .55;
    void diamonds(Offset a, Offset z, double s) {
      final len = (z - a).distance;
      final n = max(1, (len / (s * 2.6)).floor());
      for (var i = 0; i <= n; i++) {
        final p = Offset.lerp(a, z, i / n)!;
        final path = Path()
          ..moveTo(p.dx, p.dy - s)
          ..lineTo(p.dx + s, p.dy)
          ..lineTo(p.dx, p.dy + s)
          ..lineTo(p.dx - s, p.dy)
          ..close();
        canvas.drawPath(path, i.isEven ? dPaint : dPaint2);
        canvas.drawCircle(p, s * .3, Paint()..color = const Color(0xFF7E1A2A));
      }
    }

    final s = b * .22;
    diamonds(Offset(mid, mid), Offset(w - mid, mid), s);
    diamonds(Offset(mid, h - mid), Offset(w - mid, h - mid), s);
    diamonds(Offset(mid, mid), Offset(mid, h - mid), s);
    diamonds(Offset(w - mid, mid), Offset(w - mid, h - mid), s);
    // внутрішня смуга-зигзаг
    final inner = rect.deflate(b * 1.25);
    final zig = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..color = const Color(0xFFE7C77E).withValues(alpha: .55);
    canvas.drawRect(inner, zig..strokeWidth = 1);
    final zz = Path();
    final zs = b * .28;
    for (double x = inner.left; x < inner.right; x += zs) {
      zz.moveTo(x, inner.top + zs * .2);
      zz.lineTo(x + zs / 2, inner.top + zs * .8);
      zz.lineTo(x + zs, inner.top + zs * .2);
      zz.moveTo(x, inner.bottom - zs * .2);
      zz.lineTo(x + zs / 2, inner.bottom - zs * .8);
      zz.lineTo(x + zs, inner.bottom - zs * .2);
    }
    canvas.drawPath(zz, zig..strokeWidth = 1.3);
    // поле: дрібна сітка ромбів
    final field = rect.deflate(b * 1.9);
    canvas.save();
    canvas.clipRect(field);
    final lat = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = const Color(0xFFE7C77E).withValues(alpha: .07);
    const g = 34.0;
    for (double x = field.left - h; x < field.right + h; x += g) {
      canvas.drawLine(Offset(x, field.top), Offset(x + field.height, field.bottom), lat);
      canvas.drawLine(Offset(x + field.height, field.top), Offset(x, field.bottom), lat);
    }
    // центральний медальйон
    final c = field.center;
    final mr = min(field.width, field.height) * .36;
    canvas.drawPath(starPath(c, mr, mr * .78, 8), Paint()..color = const Color(0xFF1A2444).withValues(alpha: .55));
    canvas.drawPath(
        starPath(c, mr, mr * .78, 8),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.4
          ..color = K.gold.withValues(alpha: .45));
    canvas.drawPath(starPath(c, mr * .66, mr * .5, 8, rot: pi / 8), Paint()..color = const Color(0xFF7E1A2A).withValues(alpha: .6));
    canvas.drawPath(
        starPath(c, mr * .66, mr * .5, 8, rot: pi / 8),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2
          ..color = const Color(0xFFEEDFC0).withValues(alpha: .35));
    canvas.drawCircle(c, mr * .22, Paint()..color = K.gold.withValues(alpha: .22));
    canvas.drawCircle(
        c,
        mr * .22,
        Paint()
          ..style = PaintingStyle.stroke
          ..color = K.gold.withValues(alpha: .5));
    // кутові чверть-медальйони
    for (final corner in [field.topLeft, field.topRight, field.bottomLeft, field.bottomRight]) {
      canvas.drawCircle(corner, mr * .55, Paint()..color = const Color(0xFF1A2444).withValues(alpha: .5));
      canvas.drawCircle(
          corner,
          mr * .55,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.2
            ..color = K.gold.withValues(alpha: .4));
      canvas.drawCircle(corner, mr * .32, Paint()..color = const Color(0xFF7E1A2A).withValues(alpha: .5));
    }
    canvas.restore();
    // ворс
    final rnd = Random(3);
    final pile = Paint()..strokeWidth = 1;
    for (var i = 0; i < 900; i++) {
      final x = rnd.nextDouble() * w, y = rnd.nextDouble() * h;
      pile.color = (rnd.nextBool() ? Colors.black : Colors.white).withValues(alpha: .035);
      canvas.drawLine(Offset(x, y), Offset(x + 2, y + 1), pile);
    }
    // віньєтка
    canvas.drawRect(
        rect,
        Paint()
          ..shader = const RadialGradient(radius: .85, colors: [Color(0x00000000), Color(0x8C000000)], stops: [.55, 1])
              .createShader(rect));
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Орнаментальний розділювач під заголовком
class OrnamentDivider extends StatelessWidget {
  final double width;
  const OrnamentDivider({super.key, this.width = 220});
  @override
  Widget build(BuildContext context) => SizedBox(width: width, height: 18, child: CustomPaint(painter: _OrnPainter()));
}

class _OrnPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size s) {
    final c = Offset(s.width / 2, s.height / 2);
    final p = Paint()
      ..shader = const LinearGradient(colors: [Color(0x00E8B95A), K.gold, Color(0x00E8B95A)]).createShader(Offset.zero & s)
      ..strokeWidth = 1.2;
    canvas.drawLine(Offset(0, c.dy), Offset(s.width, c.dy), p);
    canvas.drawPath(starPath(c, 8, 4, 8), Paint()..color = K.gold);
    canvas.drawCircle(c - const Offset(22, 0), 2.2, Paint()..color = K.gold);
    canvas.drawCircle(c + const Offset(22, 0), 2.2, Paint()..color = K.gold);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Рамка столу з темного різьбленого дерева
BoxDecoration tableFrame() => BoxDecoration(
      borderRadius: BorderRadius.circular(26),
      gradient: const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFF5A3419), Color(0xFF3A1F0E), Color(0xFF26140A)],
      ),
      boxShadow: const [
        BoxShadow(color: Color(0xCC000000), blurRadius: 30, offset: Offset(0, 14)),
        BoxShadow(color: Color(0x33E8B95A), blurRadius: 2, spreadRadius: .5),
      ],
    );

/// Дерев'яна сорочка кістки із золотим орнаментом
void paintWoodBack(Canvas c, Rect rect, RRect rr, double u) {
  c.drawRRect(
      rr,
      Paint()
        ..shader = const LinearGradient(
                begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xFF7A4E2A), Color(0xFF4F2F16), Color(0xFF3A210E)])
            .createShader(rect));
  final grain = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = u * .02
    ..color = const Color(0x33000000);
  for (var i = 1; i < 6; i++) {
    final x = rect.left + rect.width * i / 6;
    c.drawLine(Offset(x, rect.top + u * .1), Offset(x + u * .05, rect.bottom - u * .1), grain);
  }
  c.drawRRect(
      rr.deflate(u * .1),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = u * .045
        ..color = K.gold.withValues(alpha: .8));
  final cen = rect.center;
  final s = min(rect.width, rect.height) * .3;
  c.drawPath(starPath(cen, s, s * .55, 8), Paint()..color = K.gold.withValues(alpha: .9));
  c.drawPath(
      starPath(cen, s * .55, s * .3, 4, rot: pi / 4),
      Paint()..color = const Color(0xFF4F2F16));
  c.drawCircle(cen, s * .16, Paint()..color = K.goldLight);
}

/// Сорочка у вигляді віджета (руки суперників)
class WoodBack extends StatelessWidget {
  final double w, h;
  const WoodBack({super.key, required this.w, required this.h});
  @override
  Widget build(BuildContext context) => SizedBox(width: w, height: h + 3, child: CustomPaint(painter: _BackPainter()));
}

class _BackPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size s) {
    final rect = Rect.fromLTWH(0, 0, s.width, s.height - 3);
    final u = min(rect.width, rect.height);
    final rr = RRect.fromRectAndRadius(rect, Radius.circular(u * .14));
    canvas.drawRRect(rr.shift(const Offset(0, 3)), Paint()..color = const Color(0xFF1E1007));
    canvas.drawRRect(rr.shift(const Offset(0, 4)).inflate(1), Paint()..color = const Color(0x55000000));
    paintWoodBack(canvas, rect, rr, u);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
