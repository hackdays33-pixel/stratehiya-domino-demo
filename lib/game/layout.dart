import 'dart:math';
import '../engine/rules.dart';

/// Позиція кістки на столі в «одиницях» (ширина кістки = 1, довжина = 2)
class Placement {
  final String key;
  final Tile tile;
  final int a, b; // a — верх локальної кістки
  final double cx, cy;
  final bool vertical;
  final bool aFirst; // a зверху (вертикально) або ліворуч (горизонтально)
  final String? ghostSide;
  final int seq;
  final int by;
  Placement(this.key, this.tile, this.a, this.b, this.cx, this.cy, this.vertical, this.aFirst,
      {this.ghostSide, this.seq = 0, this.by = 0});
  double get angle => vertical ? (aFirst ? 0 : pi) : (aFirst ? -pi / 2 : pi / 2);
  double get w => vertical ? 1 : 2;
  double get h => vertical ? 2 : 1;
}

class GhostSpec {
  final Tile tile;
  final String side;
  final int a, b;
  GhostSpec(this.tile, this.side, this.a, this.b);
}

List<Placement> layoutChain(MatchState s, double lim, Map<String, GhostSpec> ghosts) {
  final out = <Placement>[];
  final c = s.center;
  if (c == null) return out;
  double edgeR, edgeL;
  if (c.isDouble) {
    out.add(Placement(c.id, c.tile, c.a, c.b, 0, 0, true, true, seq: c.seq, by: c.by));
    edgeR = .5;
    edgeL = -.5;
  } else {
    out.add(Placement(c.id, c.tile, c.a, c.b, 0, 0, false, true, seq: c.seq, by: c.by));
    edgeR = 1;
    edgeL = -1;
  }
  void branch(List<(String, Tile, int, int, String?, int, int)> pieces, int sigma, double edge) {
    double x = edge, y = 0;
    int dir = sigma;
    final vd = sigma;
    for (final pc in pieces) {
      final (key, tile, a, b, ghost, seq, by) = pc;
      final dbl = tile.isDouble;
      final len = dbl ? 1.0 : 2.0;
      final limit = dbl ? lim + .6 : lim;
      if ((x + dir * len).abs() > limit) {
        out.add(Placement(key, tile, a, b, x + dir * .5, y + .5 * vd, true, vd > 0,
            ghostSide: ghost, seq: seq, by: by));
        x = x + dir;
        y = y + 2 * vd;
        dir = -dir;
      } else if (dbl) {
        out.add(Placement(key, tile, a, b, x + dir * .5, y, true, true, ghostSide: ghost, seq: seq, by: by));
        x += dir;
      } else {
        out.add(Placement(key, tile, a, b, x + dir, y, false, dir > 0, ghostSide: ghost, seq: seq, by: by));
        x += dir * 2;
      }
    }
  }

  List<(String, Tile, int, int, String?, int, int)> conv(List<Piece> l) =>
      [for (final p in l) (p.id, p.tile, p.a, p.b, null, p.seq, p.by)];
  final r = conv(s.right), l = conv(s.left);
  final gr = ghosts['right'], gl = ghosts['left'];
  if (gr != null) r.add(('ghost-right', gr.tile, gr.a, gr.b, 'right', 0, 0));
  if (gl != null) l.add(('ghost-left', gl.tile, gl.a, gl.b, 'left', 0, 0));
  branch(r, 1, edgeR);
  branch(l, -1, edgeL);
  return out;
}

class FitResult {
  final List<Placement> items;
  final double lim, u, centerX, centerY;
  FitResult(this.items, this.lim, this.u, this.centerX, this.centerY);
}

FitResult _fitFor(MatchState s, double lim, Map<String, GhostSpec> ghosts, double w, double h, double maxU) {
  final items = layoutChain(s, lim, ghosts);
  if (items.isEmpty) return FitResult(items, lim, maxU, 0, 0);
  var minX = double.infinity, maxX = -double.infinity, minY = double.infinity, maxY = -double.infinity;
  for (final it in items) {
    minX = min(minX, it.cx - it.w / 2);
    maxX = max(maxX, it.cx + it.w / 2);
    minY = min(minY, it.cy - it.h / 2);
    maxY = max(maxY, it.cy + it.h / 2);
  }
  final spanX = maxX - minX + .4, spanY = maxY - minY + .6;
  final u = min(maxU, min(w / spanX, h / spanY));
  return FitResult(items, lim, u, (minX + maxX) / 2, (minY + maxY) / 2);
}

/// Автопідбір ширини «змійки», щоб кістки лишалися максимально великими.
/// [current] — поточна ширина: змінюємо її лише коли виграш помітний (без зайвих перестановок).
FitResult fitChain(MatchState s, Map<String, GhostSpec> ghosts, double w, double h, double maxU, double? current) {
  FitResult? best;
  for (double lim = 16; lim >= 3; lim -= 1) {
    final f = _fitFor(s, lim, ghosts, w, h, maxU);
    if (best == null || f.u > best.u + 1e-6) best = f;
  }
  if (current != null) {
    final cur = _fitFor(s, current, ghosts, w, h, maxU);
    if (cur.u >= best!.u * .86) return cur;
  }
  return best!;
}
