import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../../engine/bidding.dart';
import '../../game/trick_controller.dart';
import '../../i18n.dart';
import '../../util/test_targets.dart';
import '../../util/web_bridge.dart';
import '../characters.dart';
import '../painters.dart';
import '../theme.dart';
import '../widgets.dart';

const _crimson = Color(0xFFE0301E);
const _ember = Color(0xFFFF8A3A);
const _green = Color(0xFF5FE0A0);

const _itemEmoji = {
  RaminItem.cay: '🍵',
  RaminItem.corba: '🍲',
  RaminItem.viski: '🥃',
  RaminItem.steak: '🥩',
  RaminItem.qizilSteak: '🍖',
  RaminItem.siqaret: '🚬',
};

class TrickScreen extends StatefulWidget {
  final TrickController ctl;
  final VoidCallback onMenu;
  final VoidCallback onRules;
  const TrickScreen({super.key, required this.ctl, required this.onMenu, required this.onRules});
  @override
  State<TrickScreen> createState() => _TrickScreenState();
}

class _TrickScreenState extends State<TrickScreen> with TickerProviderStateMixin {
  TrickController get ctl => widget.ctl;
  late final AnimationController pulse = AnimationController(vsync: this, duration: const Duration(milliseconds: 1100))..repeat(reverse: true);

  @override
  void initState() {
    super.initState();
    ctl.addListener(_changed);
    lang.addListener(_changed);
    TestTargets.extra = _export;
  }

  @override
  void dispose() {
    ctl.removeListener(_changed);
    lang.removeListener(_changed);
    if (TestTargets.extra == _export) TestTargets.extra = null;
    pulse.dispose();
    super.dispose();
  }

  void _changed() {
    if (mounted) setState(() {});
  }

  Map<String, Object> _export() {
    final g = ctl.game;
    if (g == null || !mounted) return {};
    return {
      'state': {
        'stage': g.stage.name,
        'phase': g.phase.name,
        'n': g.n,
        'round': g.round,
        'turn': g.turn,
        'starter': g.starter,
        'humanBid': ctl.humanBid,
        'humanPlay': ctl.humanPlay,
        'canSep': ctl.humanCanSep,
        'sep': g.sep != null,
        'sepAsk': ctl.sepAsk != null,
        'legal': [for (final t in g.legal(0)) t.id],
        'hand': [for (final t in g.hands[0]) t.id],
        'scores': g.scores,
        'bids': g.bids.map((b) => b ?? -1).toList(),
        'taken': g.taken,
        'rings': [for (var p = 0; p < 4; p++) g.ringState(p)],
        'table': ctl.table.length,
        'showResult': ctl.showResult,
        'showScore': ctl.showScore,
        'showMenu': ctl.showMenu,
        'showOrder': ctl.showOrder,
        'wrath': ctl.wrathOn,
        'event': g.lastRecord?.event ?? '',
        'history': g.history.length,
        'orders': g.orders.length,
        'spec': ctl.specLine != null,
        'target': g.target,
        'mecbur': g.mecbur,
        'loser': g.loser ?? -1,
        'lang': lang.value,
      },
    };
  }

  @override
  Widget build(BuildContext context) {
    final g = ctl.game!;
    return LayoutBuilder(builder: (context, c) {
      final wide = c.maxWidth >= 760;
      final body = SafeArea(
        child: Column(children: [
          _topBar(g, wide),
          _hud(g, wide),
          _badges(g, wide),
          Expanded(child: _table(g, wide)),
          _bidBar(g, c.maxWidth, wide),
          _hand(g, c.maxWidth, wide),
          _bottomRow(g, wide),
        ]),
      );
      return WoodBackground(
        child: Stack(children: [
          Positioned.fill(
            child: TweenAnimationBuilder<double>(
              key: ValueKey('shake' + ctl.wrathId.toString()),
              tween: Tween(begin: ctl.wrathId == 0 ? 1 : 0, end: 1),
              duration: const Duration(milliseconds: 650),
              builder: (_, v, ch) => Transform.translate(offset: Offset(sin(v * pi * 14) * 9 * (1 - v), cos(v * pi * 11) * 4 * (1 - v)), child: ch),
              child: body,
            ),
          ),
          if (ctl.showResult) Positioned.fill(child: _resultOverlay(g, wide)),
          if (ctl.showScore) Positioned.fill(child: _scoreOverlay(g, wide)),
          if (ctl.showOrder) Positioned.fill(child: _orderOverlay(g, wide)),
          if (ctl.sepAsk != null && !ctl.wrathOn) Positioned.fill(child: _sepAskOverlay(g, wide)),
          if (ctl.showMenu) Positioned.fill(child: _menuOverlay(wide)),
          if (ctl.wrathOn) Positioned.fill(child: _WrathOverlay(key: ValueKey(ctl.wrathId), who: ctl.wrathWho, line: ctl.wrathLine, wide: wide)),
        ]),
      );
    });
  }

  // ---------------- top bar ----------------
  Widget _topBar(BidGame g, bool wide) => Container(
        height: 54,
        padding: const EdgeInsets.symmetric(horizontal: 8),
        decoration: BoxDecoration(
          gradient: const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFF4A2A15), Color(0xFF2A170B)]),
          border: Border(bottom: BorderSide(color: K.gold.withValues(alpha: .7), width: 1.5)),
          boxShadow: const [BoxShadow(color: Color(0xAA000000), blurRadius: 12, offset: Offset(0, 4))],
        ),
        child: Stack(alignment: Alignment.center, children: [
          Row(children: [
            _goldRound(Icons.menu_rounded, 'btn:menu-open', () => setState(() => ctl.showMenu = true)),
            const Spacer(),
            _goldRound(Icons.table_chart_outlined, 'btn:score', () => setState(() => ctl.showScore = true)),
            const SizedBox(width: 6),
            LangPill(key: TestTargets.key('btn:lang')),
          ]),
          IgnorePointer(
            child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
              GoldText(tr('brand'), display(wide ? 28 : 23, w: FontWeight.w800, height: 1.05)),
              Text(tr('chayxana'), style: ui(8.5, color: K.muted, w: FontWeight.w800, ls: 1.6)),
            ]),
          ),
        ]),
      );

  Widget _goldRound(IconData icon, String key, VoidCallback onTap) => GestureDetector(
        key: TestTargets.key(key),
        onTap: () {
          clickSound();
          onTap();
        },
        child: Container(
          width: 38,
          height: 38,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: const RadialGradient(colors: [Color(0xFF3E2413), Color(0xFF1E1007)]),
            border: Border.all(color: K.gold, width: 1.5),
            boxShadow: [BoxShadow(color: K.gold.withValues(alpha: .25), blurRadius: 8)],
          ),
          child: Icon(icon, color: K.gold, size: 20),
        ),
      );

  // ---------------- HUD ----------------
  Widget _chip(String text, {Color? color, bool strong = false, Key? key}) => Container(
        key: key,
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3.5),
        decoration: BoxDecoration(
          color: strong ? (color ?? K.gold).withValues(alpha: .18) : const Color(0x66000000),
          borderRadius: BorderRadius.circular(99),
          border: Border.all(color: (color ?? K.gold).withValues(alpha: strong ? .85 : .35)),
        ),
        child: Text(text, style: ui(11, color: strong ? (color ?? K.goldLight) : K.ink, w: FontWeight.w800)),
      );

  Color _phaseColor(Phase p) => switch (p) {
        Phase.up => K.gold,
        Phase.hold7 => const Color(0xFF7FD3C4),
        Phase.last7 => const Color(0xFFFFD36B),
        Phase.down => _ember,
        Phase.mercy => const Color(0xFFE58FB0),
      };

  Widget _hud(BidGame g, bool wide) {
    final lead = g.lead ?? (ctl.table.isNotEmpty ? ctl.table.first.bone : null);
    final rule = lead == null ? null : leadRule(lead);
    final rec = (g.stage == Stage.roundOver || g.stage == Stage.matchOver) ? g.lastRecord : null;
    final ph = rec?.phase ?? g.phase, n = rec?.n ?? g.n, rd = rec?.round ?? g.round;
    return Padding(
      padding: const EdgeInsets.fromLTRB(6, 6, 6, 0),
      child: Wrap(alignment: WrapAlignment.center, spacing: 5, runSpacing: 4, children: [
        _chip(ctl.phaseLabel(ph), strong: true, color: _phaseColor(ph)),
        _chip(tr('round', {'r': rd}) + ' · ' + tilesN(n) + ' · ' + tr('perTrick', {'p': pointsPerTrick(n)})),
        _chip(tr('targetChip', {'t': g.target}) + (g.armed ? ' 🔥' : '')),
        if (g.mecbur) _chip('Məcbur', strong: true, color: const Color(0xFFE58FB0)),
        if (rule != null)
          _chip(tr(rule == 'free' ? 'chipFree' : (rule == 'double' ? 'chipDouble' : 'chipHighest')), strong: true, color: const Color(0xFFFFD36B)),
      ]),
    );
  }

  // ---------------- players ----------------
  Widget _badges(BidGame g, bool wide) {
    final size = wide ? 50.0 : 40.0;
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 5, 4, 2),
      child: Row(children: [
        for (var i = 0; i < 4; i++)
          Expanded(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Stack(clipBehavior: Clip.none, alignment: Alignment.center, children: [
                ActiveRing(
                  size: size + 6,
                  active: g.turn == i && (g.stage == Stage.bidding || g.stage == Stage.playing) && g.sep == null,
                  child: _BidRing(
                    key: TestTargets.key('ring:' + i.toString()),
                    size: size + 6,
                    bid: g.bids[i],
                    taken: g.taken[i],
                    state: g.ringState(i),
                    child: FaceAvatar(botFaces[i], size: size - 4, ring: const Color(0xFF3A210E)),
                  ),
                ),
                if (g.starter == i && g.stage != Stage.idle)
                  Positioned(
                    right: 0,
                    top: 0,
                    child: Container(
                      width: 17,
                      height: 17,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(shape: BoxShape.circle, color: const Color(0xFF7A2230), border: Border.all(color: K.goldLight)),
                      child: Text('1', style: ui(9.5, color: K.goldLight, w: FontWeight.w900)),
                    ),
                  ),
                for (final s in ctl.served.where((x) => x.seat == i).take(1))
                  Positioned(
                    left: -2,
                    top: -4,
                    child: TweenAnimationBuilder<double>(
                      key: ValueKey('srv' + s.id.toString()),
                      tween: Tween(begin: 0, end: 1),
                      duration: const Duration(milliseconds: 450),
                      curve: Curves.elasticOut,
                      builder: (_, v, ch) => Transform.scale(scale: v, child: ch),
                      child: Container(
                        padding: const EdgeInsets.all(2.5),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: const Color(0xEE1E1007),
                          border: Border.all(color: s.item == RaminItem.qizilSteak ? const Color(0xFFFFD36B) : K.gold, width: 1.2),
                          boxShadow: [if (s.item == RaminItem.qizilSteak) BoxShadow(color: const Color(0xFFFFC94D).withValues(alpha: .7), blurRadius: 10)],
                        ),
                        child: Text(_itemEmoji[s.item]!, style: const TextStyle(fontSize: 13, height: 1.1)),
                      ),
                    ),
                  ),
              ]),
              Text(ctl.names[i], maxLines: 1, overflow: TextOverflow.ellipsis, style: display(12, color: i == 0 ? K.goldLight : K.ink, w: FontWeight.w700)),
              Text(g.scores[i].toString(),
                  style: display(15, color: g.scores[i] >= g.target ? _ember : (g.scores[i] < 0 ? const Color(0xFFFF7A6B) : K.gold), w: FontWeight.w800, height: 1.05)),
              _bidBadge(g, i, wide),
            ]),
          ),
      ]),
    );
  }

  Widget _bidBadge(BidGame g, int i, bool wide) {
    final b = g.bids[i];
    final st = ctl.status[i];
    final rs = g.ringState(i);
    final col = switch (rs) { 'hit' => _crimson, 'over' => _ember, 'made' => _green, _ => K.gold };
    final bidTxt = b == null ? (st ?? '—') : (b == 0 ? tr('pas') : b.toString());
    final style = ui(9.5, color: K.ink, w: FontWeight.w800, height: 1.2);
    return Container(
      margin: const EdgeInsets.only(top: 2),
      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
      decoration: BoxDecoration(
        color: rs == 'hit' ? const Color(0x66E0301E) : (rs == 'over' ? const Color(0x55FF8A3A) : const Color(0xCC1E1007)),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: col.withValues(alpha: b == null ? .3 : .8)),
      ),
      child: Text(b == null ? bidTxt : bidTxt + ' · ' + g.taken[i].toString(),
          maxLines: 1, overflow: TextOverflow.ellipsis, style: style.copyWith(color: b == null ? K.muted : K.goldLight)),
    );
  }

  // ---------------- table ----------------
  Widget _table(BidGame g, bool wide) {
    final rw = wide ? 120.0 : 80.0;
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1100),
        child: Container(
          margin: const EdgeInsets.fromLTRB(8, 3, 8, 3),
          padding: const EdgeInsets.all(5),
          decoration: tableFrame(),
          child: Container(
            decoration: BoxDecoration(borderRadius: BorderRadius.circular(19), border: Border.all(color: K.gold.withValues(alpha: .65), width: 1.4)),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(18),
              child: LayoutBuilder(builder: (context, c) {
                return Stack(children: [
                  Positioned.fill(child: RepaintBoundary(child: CustomPaint(painter: CarpetPainter()))),
                  const Positioned.fill(child: LampGlow()),
                  if (ctl.wrathOn) Positioned.fill(child: IgnorePointer(child: _WrathGlow())),
                  if (ctl.sepFlash) Positioned.fill(child: IgnorePointer(child: _SepFlash(golden: g.sep?.safe ?? true))),
                  Positioned(
                      left: -4,
                      bottom: -6,
                      child: IgnorePointer(
                          child: AnimatedSwitcher(
                        duration: const Duration(milliseconds: 200),
                        child: ctl.wrathOn
                            ? SvgPicture.string(raminAngrySvg, key: const ValueKey('angry'), width: rw, height: rw * 1.25)
                            : Ramin(key: const ValueKey('calm'), width: rw),
                      ))),
                  if (ctl.biteOn) Positioned(left: rw * .62, bottom: rw * .55, child: const IgnorePointer(child: _SteakBite())),
                  Positioned(right: 10, bottom: 8, child: IgnorePointer(child: ArmuduGlass(size: wide ? 44 : 30))),
                  Positioned(top: 8, left: 0, right: 0, child: Center(child: _backsRow(g, 2, wide))),
                  Positioned(left: 6, top: 40, bottom: 40, child: Center(child: _backsCol(g, 1, wide))),
                  Positioned(right: 6, top: 40, bottom: 40, child: Center(child: _backsCol(g, 3, wide))),
                  Positioned.fill(child: _trickArea(g, c.biggest, wide)),
                  for (var p = 1; p < 4; p++)
                    if (ctl.quip[p] != null) _quipBubble(p, c.biggest, wide),
                  if (ctl.ramin != null && !ctl.wrathOn)
                    Positioned(
                      left: rw * .82,
                      bottom: rw * .98,
                      child: IgnorePointer(child: SpeechBubble(ctl.ramin!, maxWidth: wide ? 270 : 190)),
                    ),
                  if (ctl.specLine != null && !ctl.wrathOn)
                    Positioned(left: rw * .86, right: wide ? 64 : 40, bottom: 6, child: IgnorePointer(child: _guestBubble(wide))),
                  if (ctl.toast != null)
                    Positioned(
                      top: wide ? 56 : 40,
                      left: 12,
                      right: 12,
                      child: IgnorePointer(
                        child: Center(
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                            decoration: BoxDecoration(
                              color: const Color(0xE61A0E07),
                              borderRadius: BorderRadius.circular(99),
                              border: Border.all(color: K.gold.withValues(alpha: .5)),
                            ),
                            child: Text(ctl.toast!, textAlign: TextAlign.center, style: ui(12.5, w: FontWeight.w700)),
                          ),
                        ),
                      ),
                    ),
                ]);
              }),
            ),
          ),
        ),
      ),
    );
  }

  Widget _quipBubble(int p, Size sz, bool wide) {
    final w = wide ? 220.0 : 150.0;
    final pos = switch (p) {
      1 => (left: 34.0, top: sz.height * .2, right: null),
      2 => (left: (sz.width - w) / 2, top: wide ? 46.0 : 34.0, right: null),
      _ => (left: null, top: sz.height * .2, right: 34.0),
    };
    return Positioned(
      left: pos.left,
      right: pos.right,
      top: pos.top,
      child: IgnorePointer(
        child: Container(
          constraints: BoxConstraints(maxWidth: w),
          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
          decoration: BoxDecoration(
            color: const Color(0xF0FFF4E2),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: K.gold, width: 1),
            boxShadow: const [BoxShadow(color: Color(0x99000000), blurRadius: 10, offset: Offset(0, 4))],
          ),
          child: Text(ctl.names[p] + ': ' + ctl.quip[p]!, style: ui(11, color: const Color(0xFF3A2410), w: FontWeight.w800, height: 1.25)),
        ),
      ),
    );
  }

  Widget _guestBubble(bool wide) {
    final i = ctl.specWho ?? 0;
    return TweenAnimationBuilder<double>(
      key: ValueKey('spec' + ctl.specId.toString()),
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 350),
      curve: Curves.easeOutBack,
      builder: (_, v, ch) => Transform.translate(offset: Offset(0, (1 - v) * 20), child: Opacity(opacity: v.clamp(0, 1), child: ch)),
      child: Container(
        padding: const EdgeInsets.fromLTRB(5, 5, 10, 5),
        decoration: BoxDecoration(
          color: const Color(0xEE140A05),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0xFF7FD3C4).withValues(alpha: .7)),
          boxShadow: const [BoxShadow(color: Color(0x99000000), blurRadius: 10)],
        ),
        child: Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
          FaceAvatar(guestFaces[i], size: wide ? 34 : 28, ring: const Color(0xFF7FD3C4)),
          const SizedBox(width: 7),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
              Text(trList('guests')[i], style: ui(10, color: const Color(0xFF7FD3C4), w: FontWeight.w900)),
              Text(ctl.specLine!, style: ui(11.5, color: K.ink, w: FontWeight.w700, height: 1.25)),
            ]),
          ),
        ]),
      ),
    );
  }

  Widget _backsRow(BidGame g, int p, bool wide) {
    final n = g.hands[p].length;
    final w = wide ? 22.0 : 14.0;
    return Row(mainAxisSize: MainAxisSize.min, children: [
      for (var i = 0; i < n; i++) Padding(padding: const EdgeInsets.symmetric(horizontal: 1.5), child: WoodBack(w: w, h: w * 1.35)),
    ]);
  }

  Widget _backsCol(BidGame g, int p, bool wide) {
    final n = g.hands[p].length;
    final w = wide ? 34.0 : 20.0;
    return Column(mainAxisSize: MainAxisSize.min, children: [
      for (var i = 0; i < n; i++) Padding(padding: const EdgeInsets.symmetric(vertical: 1), child: WoodBack(w: w, h: w * .62)),
    ]);
  }

  /// The trick: 4 spots around the centre, a gold ring on the tile that is winning, a flight to the winner.
  Widget _trickArea(BidGame g, Size sz, bool wide) {
    final u = wide ? 30.0 : 23.0;
    final cx = sz.width / 2, cy = sz.height / 2 - 4;
    final d = min(sz.width, sz.height) * (wide ? .24 : .26);
    Offset seatPos(int s) => switch (s) { 0 => Offset(cx, cy + d * .78), 1 => Offset(cx - d * 1.05, cy), 2 => Offset(cx, cy - d * .78), _ => Offset(cx + d * 1.05, cy) };
    Offset edge(int s) => switch (s) { 0 => Offset(cx, sz.height + 40), 1 => Offset(-60, cy), 2 => Offset(cx, -60), _ => Offset(sz.width + 60, cy) };
    final win = ctl.table.isEmpty ? -1 : winningIndex(ctl.table);
    return Stack(clipBehavior: Clip.none, children: [
      for (final (i, tp) in ctl.table.indexed)
        Builder(builder: (_) {
          final horiz = tp.p == 1 || tp.p == 3;
          final w = horiz ? 2 * u : u, h = horiz ? u : 2 * u;
          final sweeping = ctl.sweepTo != null;
          final pos = sweeping ? edge(ctl.sweepTo!) : seatPos(tp.p);
          final glow = i == win ? (sweeping ? 1.0 : .7 + .3 * pulse.value) : 0.0;
          return AnimatedPositioned(
            key: ValueKey('tt' + tp.bone.id),
            duration: Duration(milliseconds: sweeping ? 480 : 1),
            curve: Curves.easeInCubic,
            left: pos.dx - w / 2,
            top: pos.dy - h / 2,
            child: AnimatedOpacity(
              duration: const Duration(milliseconds: 480),
              opacity: sweeping ? 0 : 1,
              child: TweenAnimationBuilder<double>(
                tween: Tween(begin: 0, end: 1),
                duration: Duration(milliseconds: ctl.fast ? 1 : 300),
                curve: Curves.easeOutBack,
                builder: (_, v, ch) {
                  final from = edge(tp.p) - seatPos(tp.p);
                  return Transform.translate(offset: from * (1 - v) * .5, child: Transform.scale(scale: .7 + .3 * v, child: ch));
                },
                child: Stack(clipBehavior: Clip.none, alignment: Alignment.center, children: [
                  if (i == win)
                    Positioned(
                      left: -7,
                      top: -7,
                      right: -7,
                      bottom: -7 + u * .2,
                      child: AnimatedBuilder(
                        animation: pulse,
                        builder: (_, __) => Container(
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: const Color(0xFFFFE08A), width: 2.4),
                            boxShadow: [BoxShadow(color: const Color(0xFFFFC94D).withValues(alpha: .45 + .35 * pulse.value), blurRadius: 16, spreadRadius: 2)],
                          ),
                        ),
                      ),
                    ),
                  if (horiz) TileWidget(tp.bone.a, tp.bone.b, u: u, horizontal: true, glow: glow) else TileWidget(tp.bone.b, tp.bone.a, u: u, glow: glow),
                ]),
              ),
            ),
          );
        }),
    ]);
  }

  // ---------------- bidding / status / səp ----------------
  Widget _bidBar(BidGame g, double width, bool wide) {
    if (ctl.humanCanSep) return _sepButton(g);
    if (g.stage != Stage.bidding) {
      String txt;
      if (g.stage == Stage.playing) {
        if (g.sep != null) {
          txt = tr(g.sep!.safe ? 'sepGolden' : 'sepRisky', {'name': ctl.names[g.sep!.player]});
        } else if (ctl.humanPlay) {
          final l = g.lead;
          if (l == null) {
            txt = tr('leadAny');
          } else {
            final rule = leadRule(l);
            final has = rule == 'free' || g.hands[0].any((t) => rule == 'double' ? t.isDoubleLike : t.isDouble);
            txt = has ? tr('rule_' + rule) : tr('rule_none');
          }
        } else {
          txt = tr('turnOf', {'name': ctl.names[g.turn]});
        }
      } else {
        txt = tr('roundOver');
      }
      return SizedBox(
          height: 30,
          child: Center(
              child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10),
            child: Text(txt, maxLines: 1, overflow: TextOverflow.ellipsis, style: ui(12.5, color: ctl.humanPlay ? K.goldLight : K.muted, w: FontWeight.w800)),
          )));
    }
    if (!ctl.humanBid) {
      return SizedBox(height: 30, child: Center(child: Text(tr('bidOf', {'name': ctl.names[g.turn]}), style: ui(12.5, color: K.muted, w: FontWeight.w800))));
    }
    final from = g.minBid;
    final count = g.n + 1 - from;
    final bw = ((min(width, 640) - 24 - (count - 1) * 6) / count).clamp(34.0, 64.0);
    return Padding(
      padding: const EdgeInsets.fromLTRB(10, 2, 10, 4),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Text(tr('yourBid'), style: ui(12.5, color: K.goldLight, w: FontWeight.w800)),
        const SizedBox(height: 5),
        Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          for (var b = from; b <= g.n; b++)
            Padding(
              padding: EdgeInsets.only(left: b == from ? 0 : 6),
              child: _BidButton(
                key: TestTargets.key('bid:' + b.toString()),
                label: b == 0 ? tr('pas') : b.toString(),
                width: b == 0 ? bw * 1.25 : bw,
                hinted: false,
                pas: b == 0,
                onTap: () => ctl.humanBidTap(b),
              ),
            ),
        ]),
      ]),
    );
  }

  Widget _sepButton(BidGame g) {
    final safe = g.sepSafe(0);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 2, 16, 6),
      child: AnimatedBuilder(
        animation: pulse,
        builder: (_, ch) => Transform.scale(scale: 1 + .03 * pulse.value, child: ch),
        child: GestureDetector(
          key: TestTargets.key('btn:sep'),
          onTap: ctl.humanSep,
          child: Container(
            height: 54,
            constraints: const BoxConstraints(maxWidth: 420),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xFFFFF2B0), Color(0xFFFFC94D), Color(0xFFD08A1E), Color(0xFFFFE08A)]),
              border: Border.all(color: const Color(0xFFFFF6D2), width: 1.6),
              boxShadow: [BoxShadow(color: const Color(0xFFFFC94D).withValues(alpha: safe ? .8 : .5), blurRadius: safe ? 26 : 16, spreadRadius: safe ? 2 : 0)],
            ),
            child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              const Text('✦', style: TextStyle(fontSize: 22, color: Color(0xFF6A3A06))),
              const SizedBox(width: 10),
              Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(tr(safe ? 'sepGoldBtn' : 'sepBtn'), style: display(20, color: const Color(0xFF3A1E02), w: FontWeight.w800, height: 1)),
                Text(tr(safe ? 'sepSubSafe' : 'sepSubRisky'), style: ui(10.5, color: const Color(0xFF5A3206), w: FontWeight.w800)),
              ]),
            ]),
          ),
        ),
      ),
    );
  }

  // ---------------- hand ----------------
  Widget _hand(BidGame g, double width, bool wide) {
    final hand = g.hands[0];
    final legal = ctl.humanPlay ? {for (final t in g.legal(0)) t.id} : <String>{};
    final active = ctl.humanPlay;
    final n = max(hand.length, 1);
    final u = ((min(width, 760) - 20 - n * 10) / n).clamp(24.0, wide ? 46.0 : 38.0);
    return SizedBox(
      height: 2 * u + 24,
      child: AnimatedBuilder(
        animation: pulse,
        builder: (context, _) => Row(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            for (final t in hand)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 5),
                child: GestureDetector(
                  key: TestTargets.key('hand:' + t.id),
                  onTap: () => ctl.tapHandTile(t.id),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 220),
                    curve: Curves.easeOutBack,
                    transform: Matrix4.translationValues(0, legal.contains(t.id) ? -8 : 0, 0),
                    child: AnimatedOpacity(
                      duration: const Duration(milliseconds: 200),
                      opacity: active && !legal.contains(t.id) ? .38 : 1,
                      child: TileWidget(t.b, t.a, u: u, glow: legal.contains(t.id) ? .4 + .35 * pulse.value : 0, glowColor: K.gold),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _bottomRow(BidGame g, bool wide) {
    final title = ctl.humanBid
        ? tr('yourBidShort')
        : (ctl.humanPlay
            ? tr('yourTurn')
            : (g.stage == Stage.bidding ? tr('bidOf', {'name': ctl.names[g.turn]}) : (g.stage == Stage.playing ? tr('turnOf', {'name': ctl.names[g.turn]}) : tr('roundOver'))));
    final b0 = g.bids[0];
    final free = g.freeTea(0);
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 0, 12, 8),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 760),
        child: Row(children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
              Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: display(16, color: (ctl.humanBid || ctl.humanPlay) ? K.goldLight : K.ink, w: FontWeight.w700)),
              Text(tr('bidShort') + ': ' + (b0 == null ? '—' : (b0 == 0 ? tr('pas') : b0.toString())) + ' · ' + tr('takenShort') + ': ' + g.taken[0].toString(),
                  style: ui(11.5, color: K.muted)),
            ]),
          ),
          GestureDetector(
            key: TestTargets.key('btn:ramin'),
            onTap: ctl.openOrder,
            child: Stack(clipBehavior: Clip.none, children: [
              Container(
                padding: const EdgeInsets.fromLTRB(8, 5, 14, 5),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFF4A2A15), Color(0xFF26140A)]),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: K.gold, width: 1.4),
                  boxShadow: const [BoxShadow(color: Color(0x80000000), blurRadius: 6, offset: Offset(0, 3))],
                ),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  const ArmuduGlass(size: 28),
                  const SizedBox(width: 6),
                  Text(tr('raminBtn'), style: display(14, color: K.ink, w: FontWeight.w700)),
                ]),
              ),
              if (free)
                Positioned(
                  right: -6,
                  top: -8,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1.5),
                    decoration: BoxDecoration(color: _green, borderRadius: BorderRadius.circular(99)),
                    child: Text(tr('free'), style: ui(9, color: const Color(0xFF0E2A1A), w: FontWeight.w900)),
                  ),
                ),
            ]),
          ),
        ]),
      ),
    );
  }

  // ---------------- sheets ----------------
  Widget _sheet({required Widget child, required bool wide, double maxW = 500, VoidCallback? onBackdrop}) => GestureDetector(
        onTap: onBackdrop,
        child: Container(
          color: const Color(0xA6000000),
          alignment: wide ? Alignment.center : Alignment.bottomCenter,
          child: GestureDetector(
            onTap: () {},
            child: TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: 1),
              duration: const Duration(milliseconds: 360),
              curve: Curves.easeOutCubic,
              builder: (_, v, ch) => Transform.translate(offset: Offset(0, (1 - v) * 60), child: Opacity(opacity: v, child: ch)),
              child: Container(
                constraints: BoxConstraints(maxWidth: maxW, maxHeight: MediaQuery.of(context).size.height * .9),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFF3A2112), Color(0xFF1C0F07)]),
                  borderRadius: wide ? BorderRadius.circular(24) : const BorderRadius.vertical(top: Radius.circular(24)),
                  border: Border.all(color: K.gold.withValues(alpha: .7), width: 1.5),
                  boxShadow: const [BoxShadow(color: Color(0xCC000000), blurRadius: 40)],
                ),
                child: Material(type: MaterialType.transparency, child: SingleChildScrollView(padding: const EdgeInsets.fromLTRB(16, 18, 16, 20), child: child)),
              ),
            ),
          ),
        ),
      );

  String _delta(int d) => d > 0 ? '+' + d.toString() : (d < 0 ? '−' + (-d).toString() : '0');

  Widget _eventBanner(String ev, int target) {
    final colors = switch (ev) {
      'armed' => const [Color(0xFF8E5B1B), Color(0xFFB5821A), Color(0xFF8E5B1B)],
      'last7' => const [Color(0xFF9A6A10), Color(0xFFE2A845), Color(0xFF9A6A10)],
      'mercy' => const [Color(0xFF6E2350), Color(0xFFA0457A), Color(0xFF6E2350)],
      'disarmed' => const [Color(0xFF2E3A3A), Color(0xFF44605C), Color(0xFF2E3A3A)],
      _ => const [Color(0xFF8E1B2B), Color(0xFFB5491A), Color(0xFF8E1B2B)],
    };
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        gradient: LinearGradient(colors: colors),
        border: Border.all(color: K.goldLight, width: 1.3),
        boxShadow: [BoxShadow(color: _ember.withValues(alpha: .4), blurRadius: 16)],
      ),
      child: Row(children: [
        Icon(ev == 'mercy' ? Icons.favorite_rounded : (ev == 'disarmed' ? Icons.shield_outlined : Icons.local_fire_department_rounded), color: K.goldLight, size: 24),
        const SizedBox(width: 8),
        Expanded(child: Text(tr('ev_' + ev, {'t': target}), style: ui(13, color: const Color(0xFFFFF3D6), w: FontWeight.w900, height: 1.25))),
      ]),
    );
  }

  Widget _resultOverlay(BidGame g, bool wide) {
    final r = g.lastRecord!;
    final over = g.stage == Stage.matchOver;
    final head = ui(10, color: K.muted, w: FontWeight.w800, ls: .5);
    final rows = Column(children: [
      Row(children: [
        Expanded(flex: 24, child: Text(tr('colPlayer').toUpperCase(), style: head)),
        Expanded(flex: 13, child: Text(tr('colBid').toUpperCase(), textAlign: TextAlign.center, style: head)),
        Expanded(flex: 13, child: Text(tr('colTaken').toUpperCase(), textAlign: TextAlign.center, style: head)),
        Expanded(flex: 26, child: Text(tr('colDelta').toUpperCase(), textAlign: TextAlign.center, style: head)),
        Expanded(flex: 16, child: Text(tr('colTotal').toUpperCase(), textAlign: TextAlign.right, style: head)),
      ]),
      const SizedBox(height: 6),
      for (var i = 0; i < 4; i++)
        Builder(builder: (_) {
          final d = r.deltas[i];
          final hit = r.hits.containsKey(i);
          final kind = hit ? 'hit' : resultKind(r.bids[i], r.taken[i]);
          final col = d < 0 ? const Color(0xFFFF7A6B) : (kind == 'exact' ? _green : (kind == 'over' || kind == 'passTook' ? _ember : K.goldLight));
          final isLoser = over && g.loser == i;
          return Container(
            margin: const EdgeInsets.only(bottom: 6),
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              color: d < 0 ? const Color(0x22E0301E) : (i == 0 ? K.gold.withValues(alpha: .1) : const Color(0x14FFFFFF)),
              border: Border.all(color: isLoser ? _crimson : (d < 0 ? const Color(0x66E0301E) : K.gold.withValues(alpha: i == 0 ? .45 : .12)), width: isLoser ? 1.6 : 1),
            ),
            child: Row(children: [
              Expanded(flex: 24, child: Text(ctl.names[i], maxLines: 1, overflow: TextOverflow.ellipsis, style: ui(13, w: FontWeight.w800))),
              Expanded(flex: 13, child: Text(r.bids[i] == 0 ? tr('pas') : r.bids[i].toString(), textAlign: TextAlign.center, style: display(14, color: K.ink, w: FontWeight.w800))),
              Expanded(flex: 13, child: Text(r.taken[i].toString(), textAlign: TextAlign.center, style: display(14, color: K.ink, w: FontWeight.w800))),
              Expanded(
                flex: 26,
                child: Column(children: [
                  Text(_delta(d), style: display(15, color: col, w: FontWeight.w800, height: 1.05)),
                  Text(tr('k_' + kind), maxLines: 1, overflow: TextOverflow.ellipsis, style: ui(9.5, color: col.withValues(alpha: .85), w: FontWeight.w800)),
                  if (r.ramin[i] > 0) Text('☕ −' + r.ramin[i].toString(), style: ui(9.5, color: const Color(0xFFE8C48A), w: FontWeight.w800)),
                ]),
              ),
              Expanded(
                  flex: 16,
                  child: Text(r.totals[i].toString(),
                      textAlign: TextAlign.right, style: display(15, color: r.totals[i] >= g.target ? _ember : K.goldLight, w: FontWeight.w800))),
            ]),
          );
        }),
    ]);
    final title = Text(
        tr('round', {'r': r.round}) + ' · ' + tilesN(r.n) + ' · ' + ctl.phaseLabel(r.phase) + ' · ' + tr('perTrick', {'p': pointsPerTrick(r.n)}),
        textAlign: TextAlign.center,
        style: ui(12, color: K.muted, w: FontWeight.w800));
    if (over) {
      final l = g.loser;
      final order = g.standings;
      return _sheet(
        wide: wide,
        child: Column(children: [
          const Text('🫖', style: TextStyle(fontSize: 46)),
          GoldText(l == 0 ? tr('youLost') : tr('loserIs', {'name': l == null ? '—' : ctl.names[l]}), display(23, w: FontWeight.w800)),
          const SizedBox(height: 4),
          Text(tr('loserSub'), textAlign: TextAlign.center, style: ui(12, color: K.muted, w: FontWeight.w700)),
          const SizedBox(height: 8),
          title,
          const SizedBox(height: 8),
          rows,
          const SizedBox(height: 8),
          Align(alignment: Alignment.centerLeft, child: Text(tr('matchSummary'), style: ui(10.5, color: K.muted, w: FontWeight.w800, ls: 1))),
          const SizedBox(height: 6),
          for (final (k, p) in order.indexed)
            Container(
              margin: const EdgeInsets.only(bottom: 5),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(10),
                color: p == l ? const Color(0x33E0301E) : (k == 0 ? K.gold.withValues(alpha: .12) : const Color(0x10FFFFFF)),
                border: Border.all(color: p == l ? _crimson : (k == 0 ? K.gold.withValues(alpha: .6) : const Color(0x00000000))),
              ),
              child: Row(children: [
                SizedBox(width: 24, child: Text(k == 0 ? '👑' : (k + 1).toString(), style: display(15, color: K.gold, w: FontWeight.w800))),
                Expanded(child: Text(ctl.names[p], style: ui(14, w: FontWeight.w800))),
                if (g.raminTotal[p] > 0) Padding(padding: const EdgeInsets.only(right: 10), child: Text('☕ −' + g.raminTotal[p].toString(), style: ui(11, color: const Color(0xFFE8C48A), w: FontWeight.w800))),
                Text(g.scores[p].toString(), style: display(17, color: p == l ? const Color(0xFFFF7A6B) : K.goldLight, w: FontWeight.w800)),
              ]),
            ),
          const SizedBox(height: 6),
          TeaButton(tr('scoreboard'), key: TestTargets.key('btn:score3'), small: true, icon: Icons.table_chart_outlined, onTap: () => setState(() => ctl.showScore = true)),
          const SizedBox(height: 10),
          Row(children: [
            Expanded(child: TeaButton(tr('again'), key: TestTargets.key('btn:again'), primary: true, onTap: ctl.startMatch)),
            const SizedBox(width: 10),
            Expanded(
                child: TeaButton(tr('menu'), key: TestTargets.key('btn:menu'), onTap: () {
              ctl.leave();
              widget.onMenu();
            })),
          ]),
        ]),
      );
    }
    return _sheet(
      wide: wide,
      child: Column(children: [
        GoldText(tr('roundEnd'), display(24, w: FontWeight.w800)),
        const SizedBox(height: 4),
        title,
        const SizedBox(height: 10),
        if (r.event != null) _eventBanner(r.event!, g.target),
        if (r.sepBy != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text('✦ ' + tr(r.sepSafe ? 'sepGolden' : 'sepRisky', {'name': ctl.names[r.sepBy!]}), style: ui(12, color: const Color(0xFFFFD36B), w: FontWeight.w800)),
          ),
        rows,
        const SizedBox(height: 6),
        Text(tr('nextIs', {'n': tilesN(g.n), 'phase': ctl.phaseLabel(g.phase)}), style: ui(12.5, color: K.goldLight, w: FontWeight.w800)),
        const SizedBox(height: 10),
        Row(children: [
          Expanded(child: TeaButton(tr('scoreboard'), key: TestTargets.key('btn:score2'), icon: Icons.table_chart_outlined, onTap: () => setState(() => ctl.showScore = true))),
          const SizedBox(width: 10),
          Expanded(child: TeaButton(tr('nextRound'), key: TestTargets.key('btn:next'), primary: true, onTap: ctl.nextRound)),
        ]),
      ]),
    );
  }

  Widget _scoreOverlay(BidGame g, bool wide) {
    final h = g.history;
    final head = ui(10.5, color: K.muted, w: FontWeight.w800);
    Widget cell(RoundRecord r, int p) {
      final d = r.deltas[p];
      final hit = r.hits.containsKey(p);
      return Expanded(
        flex: 10,
        child: Column(children: [
          Text((r.bids[p] == 0 ? tr('pas') : r.bids[p].toString()) + '/' + r.taken[p].toString(), style: ui(10, color: hit ? const Color(0xFFFF7A6B) : K.muted, w: FontWeight.w700)),
          Text(_delta(d), style: ui(12.5, color: d < 0 ? const Color(0xFFFF7A6B) : (resultKind(r.bids[p], r.taken[p]) == 'exact' ? _green : K.goldLight), w: FontWeight.w900)),
          if (r.ramin[p] > 0) Text('☕−' + r.ramin[p].toString(), style: ui(9.5, color: const Color(0xFFE8C48A), w: FontWeight.w800)),
          Text(r.totals[p].toString(), style: display(12.5, color: r.totals[p] >= g.target ? _ember : K.ink, w: FontWeight.w800)),
        ]),
      );
    }

    final pendingRamin = g.raminRound.any((x) => x > 0);
    return _sheet(
      wide: wide,
      maxW: 620,
      onBackdrop: () => setState(() => ctl.showScore = false),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Center(child: GoldText(tr('scoreboard'), display(24, w: FontWeight.w800))),
        const SizedBox(height: 2),
        Center(child: Text(tr('sbHint'), style: ui(11, color: K.muted))),
        Center(child: Text(tr('sbRamin'), style: ui(11, color: const Color(0xFFE8C48A)))),
        const SizedBox(height: 10),
        Row(children: [
          Expanded(flex: 9, child: Text('#', style: head)),
          for (var p = 0; p < 4; p++) Expanded(flex: 10, child: Text(ctl.names[p], maxLines: 1, overflow: TextOverflow.ellipsis, textAlign: TextAlign.center, style: head.copyWith(color: p == 0 ? K.goldLight : K.muted))),
        ]),
        const SizedBox(height: 4),
        if (h.isEmpty) Padding(padding: const EdgeInsets.all(16), child: Center(child: Text(tr('noRounds'), style: ui(13, color: K.muted)))),
        for (final r in h) ...[
          Container(
            padding: const EdgeInsets.symmetric(vertical: 5, horizontal: 4),
            margin: const EdgeInsets.only(bottom: 3),
            decoration: BoxDecoration(
              color: _phaseColor(r.phase).withValues(alpha: r.phase == Phase.up || r.phase == Phase.hold7 ? .06 : .16),
              borderRadius: BorderRadius.circular(9),
              border: r.event != null ? Border.all(color: _phaseColor(r.phase).withValues(alpha: .8), width: 1.1) : null,
            ),
            child: Row(children: [
              Expanded(
                flex: 9,
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(r.round.toString(), style: display(13, color: K.gold, w: FontWeight.w800)),
                  Text(
                      (switch (r.phase) { Phase.up => '↑', Phase.hold7 => '=', Phase.last7 => 'AY', Phase.down => '↓', Phase.mercy => '♥' }) + ' ' + tilesN(r.n),
                      style: ui(9.5, color: K.muted, w: FontWeight.w800)),
                  if (r.sepBy != null) Text('✦ səp', style: ui(9, color: const Color(0xFFFFD36B), w: FontWeight.w900)),
                ]),
              ),
              for (var p = 0; p < 4; p++) cell(r, p),
            ]),
          ),
          if (r.event != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 5),
              child: Text(tr('ev_' + r.event!, {'t': g.target}), textAlign: TextAlign.center, style: ui(10.5, color: _phaseColor(r.phase), w: FontWeight.w800)),
            ),
        ],
        const SizedBox(height: 6),
        _sumRow(tr('raminRow') + ' ☕', [for (var p = 0; p < 4; p++) g.raminTotal[p] == 0 ? '0' : '−' + g.raminTotal[p].toString()], const Color(0xFFE8C48A),
            note: pendingRamin ? [for (var p = 0; p < 4; p++) g.raminRound[p] > 0 ? '(−' + g.raminRound[p].toString() + ')' : ''] : null),
        const SizedBox(height: 4),
        _sumRow(tr('totalRow'), [for (var p = 0; p < 4; p++) g.scores[p].toString()], K.goldLight, strong: true),
        const SizedBox(height: 12),
        TeaButton(tr('close'), key: TestTargets.key('btn:close-score'), primary: true, onTap: () => setState(() => ctl.showScore = false)),
      ]),
    );
  }

  Widget _sumRow(String label, List<String> vals, Color col, {bool strong = false, List<String>? note}) => Container(
        padding: const EdgeInsets.symmetric(vertical: 7, horizontal: 4),
        decoration: BoxDecoration(
          color: col.withValues(alpha: .1),
          borderRadius: BorderRadius.circular(9),
          border: Border.all(color: col.withValues(alpha: .55)),
        ),
        child: Row(children: [
          Expanded(flex: 9, child: Text(label, style: ui(11, color: col, w: FontWeight.w900))),
          for (var p = 0; p < 4; p++)
            Expanded(
              flex: 10,
              child: Column(children: [
                Text(vals[p], textAlign: TextAlign.center, style: strong ? display(15, color: col, w: FontWeight.w800) : ui(12.5, color: col, w: FontWeight.w900)),
                if (note != null && note[p].isNotEmpty) Text(note[p], style: ui(9, color: col.withValues(alpha: .8), w: FontWeight.w700)),
              ]),
            ),
        ]),
      );

  // ---------------- Ramin's menu ----------------
  Widget _orderOverlay(BidGame g, bool wide) {
    final free = g.freeTea(0);
    Widget priceBtn(RaminItem it, bool table) {
      final isFree = free && it == RaminItem.cay && !table;
      final p = raminPrice(it, table);
      return Expanded(
        child: GestureDetector(
          key: TestTargets.key('order:' + it.name + (table ? ':t' : ':s')),
          onTap: () => ctl.orderRamin(it, table),
          child: Container(
            height: 40,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(10),
              gradient: table
                  ? const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFF7A2230), Color(0xFF4E0F1B)])
                  : const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFFFFE29A), Color(0xFFE2A845), Color(0xFFB9781F)]),
              border: Border.all(color: isFree ? _green : (table ? K.gold.withValues(alpha: .7) : const Color(0xFFFFF0C4)), width: isFree ? 2 : 1),
            ),
            child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
              Text(tr(table ? 'masaya' : 'ozume'), maxLines: 1, overflow: TextOverflow.ellipsis, style: ui(8.5, color: table ? K.goldLight : const Color(0xFF3A2206), w: FontWeight.w900)),
              Text(isFree ? tr('free') : '−' + p.toString(), style: display(14, color: table ? K.goldLight : const Color(0xFF2E1A04), w: FontWeight.w800, height: 1.1)),
            ]),
          ),
        ),
      );
    }

    Widget item(RaminItem it) => Container(
          padding: const EdgeInsets.fromLTRB(8, 8, 8, 8),
          decoration: BoxDecoration(
            color: it == RaminItem.qizilSteak ? const Color(0x22FFD36B) : const Color(0x14FFFFFF),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: it == RaminItem.qizilSteak ? const Color(0xFFFFD36B) : K.gold.withValues(alpha: .25)),
          ),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Row(children: [
              Text(_itemEmoji[it]!, style: const TextStyle(fontSize: 24)),
              const SizedBox(width: 6),
              Expanded(child: Text(tr('item_' + it.name), maxLines: 1, overflow: TextOverflow.ellipsis, style: display(14.5, color: K.ink, w: FontWeight.w700))),
            ]),
            const SizedBox(height: 7),
            Row(children: [priceBtn(it, false), const SizedBox(width: 6), priceBtn(it, true)]),
          ]),
        );

    final items = RaminItem.values;
    return _sheet(
      wide: wide,
      onBackdrop: () => setState(() => ctl.showOrder = false),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          const Ramin(width: 54),
          const SizedBox(width: 8),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              GoldText(tr('raminMenu'), display(21, w: FontWeight.w800)),
              const SizedBox(height: 2),
              Text(tr('raminMenuSub'), style: ui(11.5, color: K.muted, height: 1.3)),
            ]),
          ),
        ]),
        const SizedBox(height: 10),
        if (free)
          Container(
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
            decoration: BoxDecoration(color: _green.withValues(alpha: .14), borderRadius: BorderRadius.circular(10), border: Border.all(color: _green.withValues(alpha: .7))),
            child: Text('🍵 ' + tr('freeTea'), style: ui(12, color: _green, w: FontWeight.w800)),
          ),
        for (var k = 0; k < items.length; k += 2)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Expanded(child: item(items[k])),
              const SizedBox(width: 8),
              Expanded(child: item(items[k + 1])),
            ]),
          ),
        const SizedBox(height: 4),
        Text(tr('raminSpent', {'p': g.raminTotal[0]}), textAlign: TextAlign.center, style: ui(11.5, color: const Color(0xFFE8C48A), w: FontWeight.w800)),
        const SizedBox(height: 10),
        TeaButton(tr('close'), key: TestTargets.key('btn:close-order'), onTap: () => setState(() => ctl.showOrder = false)),
      ]),
    );
  }

  // ---------------- someone səps and you hold a stronger tile ----------------
  Widget _sepAskOverlay(BidGame g, bool wide) {
    final s = g.sep?.player ?? 1;
    final d = g.sepCurrent;
    final t = d == null ? null : g.beaterFor(0, d);
    if (d == null || t == null) return const SizedBox.shrink();
    final b0 = g.bids[0] ?? 0;
    return _sheet(
      wide: wide,
      child: Column(children: [
        GoldText(tr('sepAskTitle', {'name': ctl.names[s]}), display(23, w: FontWeight.w800)),
        const SizedBox(height: 10),
        Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          TileWidget(d.b, d.a, u: 30),
          const SizedBox(width: 18),
          Text('vs', style: display(18, color: K.muted)),
          const SizedBox(width: 18),
          TileWidget(t.b, t.a, u: 30, glow: .8),
        ]),
        const SizedBox(height: 10),
        Text(tr('sepAskBody', {'d': d.toString(), 't': t.toString()}), textAlign: TextAlign.center, style: ui(13, height: 1.35, w: FontWeight.w700)),
        const SizedBox(height: 4),
        Text(tr('sepAskYou', {'b': b0 == 0 ? tr('pas') : b0, 'k': g.taken[0]}), style: ui(12, color: K.muted, w: FontWeight.w800)),
        const SizedBox(height: 14),
        Row(children: [
          Expanded(child: TeaButton(tr('letBtn'), key: TestTargets.key('btn:sep-let'), onTap: () => ctl.humanSepAnswer(false))),
          const SizedBox(width: 10),
          Expanded(child: TeaButton(tr('hitBtn'), key: TestTargets.key('btn:sep-hit'), primary: true, icon: Icons.bolt_rounded, onTap: () => ctl.humanSepAnswer(true))),
        ]),
      ]),
    );
  }

  Widget _menuOverlay(bool wide) => _sheet(
        wide: wide,
        onBackdrop: () => setState(() => ctl.showMenu = false),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Center(child: GoldText(tr('menu'), display(24, w: FontWeight.w800))),
          const SizedBox(height: 8),
          FieldLabel(tr('language')),
          const LangSeg(),
          const SizedBox(height: 6),
          TeaToggle(value: soundOn, onChanged: (v) => setState(() => soundOn = v), label: Text(tr('sound'), style: ui(14, w: FontWeight.w700))),
          const SizedBox(height: 14),
          TeaButton(tr('rules'), icon: Icons.menu_book_rounded, onTap: () {
            setState(() => ctl.showMenu = false);
            widget.onRules();
          }),
          const SizedBox(height: 14),
          Row(children: [
            Expanded(child: TeaButton(tr('stay'), key: TestTargets.key('btn:stay'), onTap: () => setState(() => ctl.showMenu = false))),
            const SizedBox(width: 10),
            Expanded(
                child: TeaButton(tr('leave'), key: TestTargets.key('btn:leave'), primary: true, onTap: () {
              ctl.leave();
              widget.onMenu();
            })),
          ]),
        ]),
      );
}

/// The bid ring around a player: one slice per bid trick, filling as tricks come in.
/// Red — "vuruldu" (the bid can't be made any more), orange — "artıq yedi" (more than the bid).
class _BidRing extends StatelessWidget {
  final double size;
  final int? bid;
  final int taken;
  final String state;
  final Widget child;
  const _BidRing({super.key, required this.size, required this.bid, required this.taken, required this.state, required this.child});
  @override
  Widget build(BuildContext context) => SizedBox(
        width: size,
        height: size,
        child: Stack(alignment: Alignment.center, children: [
          TweenAnimationBuilder<double>(
            tween: Tween(end: taken.toDouble()),
            duration: const Duration(milliseconds: 420),
            builder: (_, v, __) => CustomPaint(size: Size.square(size), painter: _BidRingPainter(bid, v, state)),
          ),
          child,
        ]),
      );
}

class _BidRingPainter extends CustomPainter {
  final int? bid;
  final double taken;
  final String state;
  _BidRingPainter(this.bid, this.taken, this.state);
  @override
  void paint(Canvas c, Size s) {
    final r = (Offset.zero & s).deflate(2.5);
    final track = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4
      ..color = const Color(0x40000000);
    c.drawArc(r, 0, 2 * pi, false, track);
    final b = bid;
    if (b == null) return;
    final full = switch (state) { 'hit' => _crimson, 'over' => _ember, 'made' => _green, _ => K.gold };
    Paint seg(Color col) => Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.butt
      ..color = col;
    if (b == 0) {
      // PAS: thin dashed ring
      for (var k = 0; k < 16; k++) {
        c.drawArc(r, -pi / 2 + k * 2 * pi / 16, 2 * pi / 32, false, seg(state == 'over' ? _ember : K.gold.withValues(alpha: .45))..strokeWidth = 2.2);
      }
      return;
    }
    if (state == 'hit' || state == 'over') {
      c.drawArc(r, 0, 2 * pi, false, seg(full.withValues(alpha: .35)));
    }
    final gap = b == 1 ? 0.0 : .22;
    final sweep = 2 * pi / b;
    for (var k = 0; k < b; k++) {
      final start = -pi / 2 + k * sweep + gap / 2;
      final len = sweep - gap;
      c.drawArc(r, start, len, false, seg(const Color(0x55FFFFFF)));
      final f = (taken - k).clamp(0.0, 1.0);
      if (f > 0) {
        c.drawArc(r, start, len * f, false, seg(full)..maskFilter = null);
      }
    }
    if (state == 'hit' || state == 'over') {
      c.drawArc(r.inflate(2), 0, 2 * pi, false, Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = full.withValues(alpha: .9)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3));
    }
  }

  @override
  bool shouldRepaint(_BidRingPainter o) => o.bid != bid || o.taken != taken || o.state != state;
}

/// Golden flash over the table when someone səps.
class _SepFlash extends StatelessWidget {
  final bool golden;
  const _SepFlash({required this.golden});
  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: 1),
        duration: const Duration(milliseconds: 1500),
        builder: (_, v, __) {
          final a = sin(v * pi);
          return Stack(children: [
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: RadialGradient(radius: .9, colors: [
                    const Color(0xFFFFE08A).withValues(alpha: (golden ? .55 : .3) * a),
                    const Color(0x00FFC94D),
                  ]),
                ),
              ),
            ),
            Center(
              child: Transform.scale(
                scale: .6 + .6 * v,
                child: Opacity(
                  opacity: a.clamp(0, 1),
                  child: Text(golden ? 'QIZIL SƏP' : 'SƏP',
                      style: display(44, color: const Color(0xFFFFE9A8), w: FontWeight.w800).copyWith(shadows: const [
                        Shadow(color: Color(0xFFB9781F), blurRadius: 20),
                        Shadow(color: Color(0xFF000000), blurRadius: 4, offset: Offset(0, 3)),
                      ])),
                ),
              ),
            ),
          ]);
        },
      );
}

/// Ramin takes a bite of the golden steak (Axırıncı Yeddi).
class _SteakBite extends StatefulWidget {
  const _SteakBite();
  @override
  State<_SteakBite> createState() => _SteakBiteState();
}

class _SteakBiteState extends State<_SteakBite> with SingleTickerProviderStateMixin {
  late final AnimationController c = AnimationController(vsync: this, duration: const Duration(milliseconds: 520))..repeat(reverse: true);
  @override
  void dispose() {
    c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: c,
        builder: (_, __) => Transform.rotate(
          angle: -.25 + .2 * c.value,
          child: Transform.scale(
            scale: 1 + .12 * c.value,
            child: Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(shape: BoxShape.circle, boxShadow: [BoxShadow(color: const Color(0xFFFFC94D).withValues(alpha: .8), blurRadius: 18)]),
              child: const Text('🍖', style: TextStyle(fontSize: 30)),
            ),
          ),
        ),
      );
}

/// Кнопка замовлення: Пас / 1..N
class _BidButton extends StatefulWidget {
  final String label;
  final double width;
  final bool hinted, pas;
  final VoidCallback onTap;
  const _BidButton({super.key, required this.label, required this.width, required this.hinted, required this.pas, required this.onTap});
  @override
  State<_BidButton> createState() => _BidButtonState();
}

class _BidButtonState extends State<_BidButton> {
  bool down = false;
  @override
  Widget build(BuildContext context) => GestureDetector(
        onTapDown: (_) => setState(() => down = true),
        onTapUp: (_) => setState(() => down = false),
        onTapCancel: () => setState(() => down = false),
        onTap: widget.onTap,
        child: AnimatedScale(
          scale: down ? .92 : 1,
          duration: const Duration(milliseconds: 90),
          child: Container(
            width: widget.width,
            height: 46,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(13),
              gradient: widget.pas
                  ? const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFF7A2230), Color(0xFF4E0F1B)])
                  : const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFFFFE29A), Color(0xFFE2A845), Color(0xFFB9781F)]),
              border: Border.all(color: widget.hinted ? const Color(0xFF5FE0A0) : (widget.pas ? K.gold.withValues(alpha: .7) : const Color(0xFFFFF0C4)), width: widget.hinted ? 2.6 : 1),
              boxShadow: [
                if (widget.hinted) BoxShadow(color: const Color(0xFF5FE0A0).withValues(alpha: .6), blurRadius: 14),
                const BoxShadow(color: Color(0x80000000), blurRadius: 6, offset: Offset(0, 3)),
              ],
            ),
            child: FittedBox(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Text(widget.label, style: display(widget.pas ? 16 : 20, color: widget.pas ? K.goldLight : const Color(0xFF2E1A04), w: FontWeight.w800)),
              ),
            ),
          ),
        ),
      );
}

/// Багряне полум'я по краях столу під час «Гніву Раміна»
class _WrathGlow extends StatefulWidget {
  @override
  State<_WrathGlow> createState() => _WrathGlowState();
}

class _WrathGlowState extends State<_WrathGlow> with SingleTickerProviderStateMixin {
  late final AnimationController c = AnimationController(vsync: this, duration: const Duration(milliseconds: 420))..repeat(reverse: true);
  @override
  void dispose() {
    c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: c,
        builder: (_, __) => DecoratedBox(
          decoration: BoxDecoration(
            gradient: RadialGradient(radius: 1.0, colors: [
              const Color(0x00000000),
              _crimson.withValues(alpha: .25 + .2 * c.value),
              const Color(0xFF5A0000).withValues(alpha: .6),
            ], stops: const [.45, .8, 1]),
          ),
        ),
      );
}

/// Повноекранний «Гнів Раміна»
class _WrathOverlay extends StatefulWidget {
  final String who, line;
  final bool wide;
  const _WrathOverlay({super.key, required this.who, required this.line, required this.wide});
  @override
  State<_WrathOverlay> createState() => _WrathOverlayState();
}

class _WrathOverlayState extends State<_WrathOverlay> with TickerProviderStateMixin {
  late final AnimationController intro = AnimationController(vsync: this, duration: const Duration(milliseconds: 700))..forward();
  late final AnimationController flick = AnimationController(vsync: this, duration: const Duration(milliseconds: 300))..repeat(reverse: true);
  @override
  void dispose() {
    intro.dispose();
    flick.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final rw = widget.wide ? 170.0 : 130.0;
    return IgnorePointer(
      child: AnimatedBuilder(
        animation: Listenable.merge([intro, flick]),
        builder: (_, __) {
          final v = Curves.elasticOut.transform(intro.value.clamp(0, 1));
          final f = flick.value;
          return Stack(children: [
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: RadialGradient(radius: 1.1, colors: [
                    const Color(0xFF3A0500).withValues(alpha: .55 * intro.value),
                    const Color(0xFF8A0E00).withValues(alpha: (.55 + .15 * f) * intro.value),
                    const Color(0xFF1A0000).withValues(alpha: .85 * intro.value),
                  ], stops: const [0, .6, 1]),
                ),
              ),
            ),
            Center(
              child: Transform.scale(
                scale: .4 + .6 * v,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 18),
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    Stack(alignment: Alignment.center, children: [
                      Container(
                        width: rw * 1.35,
                        height: rw * 1.35,
                        decoration: BoxDecoration(shape: BoxShape.circle, boxShadow: [
                          BoxShadow(color: _crimson.withValues(alpha: .65 + .25 * f), blurRadius: 60 + 20 * f, spreadRadius: 6),
                          BoxShadow(color: _ember.withValues(alpha: .5), blurRadius: 30, spreadRadius: -6),
                        ]),
                      ),
                      Transform.rotate(angle: sin(f * pi) * .03, child: SvgPicture.string(raminAngrySvg, width: rw, height: rw * 1.25)),
                    ]),
                    const SizedBox(height: 6),
                    ShaderMask(
                      shaderCallback: (r) => const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFFFFF2B0), Color(0xFFFFA030), Color(0xFFE0301E)]).createShader(r),
                      child: Text(tr('wrath'),
                          textAlign: TextAlign.center,
                          style: display(widget.wide ? 50 : 36, color: Colors.white, w: FontWeight.w800, height: 1.05).copyWith(shadows: [
                            Shadow(color: _crimson.withValues(alpha: .9), blurRadius: 18 + 10 * f),
                            const Shadow(color: Color(0xFF000000), blurRadius: 4, offset: Offset(0, 3)),
                          ])),
                    ),
                    const SizedBox(height: 8),
                    Text(widget.who, textAlign: TextAlign.center, style: ui(14.5, color: const Color(0xFFFFE3C9), w: FontWeight.w900, height: 1.3)),
                    const SizedBox(height: 10),
                    Container(
                      constraints: const BoxConstraints(maxWidth: 360),
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                      decoration: BoxDecoration(
                        color: const Color(0xE6FFF4E2),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: _ember, width: 1.6),
                        boxShadow: [BoxShadow(color: _crimson.withValues(alpha: .6), blurRadius: 20)],
                      ),
                      child: Text('«' + widget.line + '»', textAlign: TextAlign.center, style: ui(14, color: const Color(0xFF5A1206), w: FontWeight.w800, height: 1.35)),
                    ),
                  ]),
                ),
              ),
            ),
          ]);
        },
      ),
    );
  }
}
