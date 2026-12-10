import 'dart:math';
import 'package:flame/components.dart';
import 'package:flame/effects.dart';
import 'package:flame/events.dart';
import 'package:flame/game.dart';
import 'package:flutter/animation.dart';
import 'package:flutter/painting.dart';
import '../engine/rules.dart';
import '../ui/painters.dart';
import '../ui/theme.dart';
import 'controller.dart';
import 'layout.dart';

/// Стіл на Flame: кістки, анімації, автомасштаб «змійки».
class BoardGame extends FlameGame {
  final GameController ctl;
  BoardGame(this.ctl);

  final PositionComponent root = PositionComponent();
  final Map<String, TileComp> tiles = {};
  final List<GhostComp> ghosts = [];
  int _version = -1;
  int _round = -1;
  int _match = -1;
  double? _lim;
  bool _placed = false;
  Vector2? _lastSize;

  @override
  Color backgroundColor() => const Color(0x00000000);

  @override
  Future<void> onLoad() async {
    add(root);
  }

  @override
  void update(double dt) {
    super.update(dt);
    if (ctl.boardVersion != _version || _lastSize != size) {
      _version = ctl.boardVersion;
      final resized = _lastSize != null && _lastSize != size;
      _lastSize = size.clone();
      sync(resized: resized);
    }
  }

  Map<String, GhostSpec> _ghostSpecs(MatchState s) {
    final sel = ctl.selected;
    final out = <String, GhostSpec>{};
    if (sel == null || sel.sides.length < 2) return out;
    for (final side in sel.sides) {
      final end = side == 'left' ? s.leftEnd! : s.rightEnd!;
      out[side] = GhostSpec(sel.tile, side, end, sel.tile.a == end ? sel.tile.b : sel.tile.a);
    }
    return out;
  }

  void sync({bool resized = false}) {
    final s = ctl.state;
    if (s == null || size.x < 10 || size.y < 10) return;
    if (s.round != _round || ctl.matchId != _match || s.center == null) {
      for (final t in tiles.values) {
        t.removeFromParent();
      }
      tiles.clear();
      _round = s.round;
      _match = ctl.matchId;
      _lim = null;
      _placed = false;
    }
    for (final g in ghosts) {
      g.removeFromParent();
    }
    ghosts.clear();
    if (s.center == null) return;

    final maxU = min(size.x, size.y) < 500 ? 34.0 : 48.0;
    final fit = fitChain(s, _ghostSpecs(s), size.x - 8, size.y - 8, maxU, _lim);
    _lim = fit.lim;
    final u = fit.u;
    final target = Vector2(size.x / 2 - fit.centerX * u, size.y / 2 - fit.centerY * u);
    root.children.whereType<Effect>().toList().forEach((e) => e.removeFromParent());
    if (!_placed || resized || ctl.fast) {
      root.position = target;
      root.scale = Vector2.all(u);
      _placed = true;
    } else {
      root.add(MoveEffect.to(target, EffectController(duration: .4, curve: Curves.easeOutCubic)));
      root.add(ScaleEffect.to(Vector2.all(u), EffectController(duration: .4, curve: Curves.easeOutCubic)));
    }

    for (final it in fit.items) {
      final pos = Vector2(it.cx, it.cy);
      if (it.ghostSide != null) {
        final g = GhostComp(it, ctl)
          ..position = pos
          ..angle = it.angle;
        ghosts.add(g);
        root.add(g);
        continue;
      }
      var comp = tiles[it.key];
      final isLast = it.seq == s.seq;
      if (comp == null) {
        comp = TileComp(it.a, it.b)
          ..highlight = isLast
          ..priority = it.seq;
        tiles[it.key] = comp;
        root.add(comp);
        if (ctl.fast) {
          comp
            ..position = pos
            ..angle = it.angle
            ..faceUp = true;
        } else {
          // вилітає від гравця, перевертається й лягає на стіл
          final from = _seatPoint(it.by, target, u);
          comp
            ..position = from
            ..angle = it.angle + (it.by.isEven ? .7 : -.7)
            ..scale = Vector2.all(1.25)
            ..faceUp = false;
          comp.add(MoveEffect.to(pos, EffectController(duration: .5, curve: Curves.easeOutCubic)));
          comp.add(RotateEffect.to(it.angle, EffectController(duration: .5, curve: Curves.easeOutBack)));
          comp.add(SequenceEffect([
            ScaleEffect.to(Vector2(.05, 1.3), EffectController(duration: .17, curve: Curves.easeIn),
                onComplete: () => comp!.faceUp = true),
            ScaleEffect.to(Vector2(1.08, 1.08), EffectController(duration: .2, curve: Curves.easeOut)),
            ScaleEffect.to(Vector2.all(1), EffectController(duration: .14)),
          ]));
        }
      } else {
        comp.highlight = isLast;
        final moved = (comp.targetPos == null || comp.targetPos!.distanceTo(pos) > .001 || (comp.targetAngle ?? 0) != it.angle);
        if (moved && comp.targetPos != null) {
          comp.children.whereType<MoveEffect>().toList().forEach((e) => e.removeFromParent());
          comp.children.whereType<RotateEffect>().toList().forEach((e) => e.removeFromParent());
          if (ctl.fast) {
            comp.position = pos;
            comp.angle = it.angle;
          } else {
            comp.add(MoveEffect.to(pos, EffectController(duration: .45, curve: Curves.easeInOutCubic)));
            comp.add(RotateEffect.to(_nearest(comp.angle, it.angle), EffectController(duration: .45, curve: Curves.easeInOutCubic)));
          }
        }
      }
      comp.targetPos = pos;
      comp.targetAngle = it.angle;
    }
  }

  double _nearest(double from, double to) {
    var d = (to - from) % (2 * pi);
    if (d > pi) d -= 2 * pi;
    return from + d;
  }

  Vector2 _seatPoint(int seat, Vector2 rootPos, double u) {
    final c = size / 2;
    final px = switch (seat) {
      0 => Vector2(c.x, size.y + 60),
      1 => Vector2(-60, c.y),
      2 => Vector2(c.x, -60),
      _ => Vector2(size.x + 60, c.y),
    };
    return (px - rootPos) / u;
  }

  /// Глобальні (у межах GameWidget) центри «привидів» для автотестів
  List<Map<String, Object>> ghostCenters() => [
        for (final g in ghosts)
          {
            'side': g.place.ghostSide!,
            'x': root.position.x + g.position.x * root.scale.x,
            'y': root.position.y + g.position.y * root.scale.y
          }
      ];
}

class TileComp extends PositionComponent {
  final int a, b;
  bool faceUp = true;
  bool highlight = false;
  double _t = 0;
  Vector2? targetPos;
  double? targetAngle;
  TileComp(this.a, this.b) : super(size: Vector2(1, 2), anchor: Anchor.center);

  @override
  void update(double dt) {
    _t += dt;
  }

  @override
  void render(Canvas canvas) {
    final glow = highlight ? .55 + .25 * sin(_t * 3) : 0.0;
    paintTile(canvas, 1, a, b, angle: angle, faceUp: faceUp, glow: glow);
  }
}

class GhostComp extends PositionComponent with TapCallbacks {
  final Placement place;
  final GameController ctl;
  double _t = 0;
  GhostComp(this.place, this.ctl) : super(size: Vector2(1, 2), anchor: Anchor.center, priority: 1000);

  @override
  bool containsLocalPoint(Vector2 p) => p.x > -.6 && p.x < 1.6 && p.y > -.6 && p.y < 2.6;

  @override
  void update(double dt) => _t += dt;

  @override
  void onTapUp(TapUpEvent event) => ctl.chooseSide(place.ghostSide!);

  @override
  void render(Canvas canvas) {
    final pulse = .5 + .5 * sin(_t * 5);
    final rr = RRect.fromRectAndRadius(const Rect.fromLTWH(0, 0, 1, 2), const Radius.circular(.17));
    canvas.drawRRect(
        rr.inflate(.16),
        Paint()
          ..color = K.gold.withValues(alpha: .35 + .35 * pulse)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, .22));
    canvas.saveLayer(const Rect.fromLTWH(-1, -1, 3, 4), Paint()..color = const Color(0x99FFFFFF));
    paintTile(canvas, 1, place.a, place.b, angle: angle, glow: 0);
    canvas.restore();
    canvas.drawRRect(
        rr,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = .07
          ..color = K.goldLight);
    // напис «сюди» без повороту
    canvas.save();
    canvas.translate(.5, 1);
    canvas.rotate(-angle);
    final u = (parent as PositionComponent?)?.scale.x ?? 30;
    canvas.scale(1 / u);
    final tp = TextPainter(
      text: TextSpan(text: 'сюди', style: ui(12, color: const Color(0xFF2E1A04), w: FontWeight.w800)),
      textDirection: TextDirection.ltr,
    )..layout();
    final bg = RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset.zero, width: tp.width + 12, height: tp.height + 4), const Radius.circular(6));
    canvas.drawRRect(bg, Paint()..shader = goldGradient.createShader(bg.outerRect));
    tp.paint(canvas, Offset(-tp.width / 2, -tp.height / 2));
    canvas.restore();
  }
}
