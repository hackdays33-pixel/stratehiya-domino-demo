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
        'humanBid': ctl.humanBid,
        'humanPlay': ctl.humanPlay,
        'legal': [for (final t in g.legal(0)) t.id],
        'hand': [for (final t in g.hands[0]) t.id],
        'scores': g.scores,
        'bids': g.bids.map((b) => b ?? -1).toList(),
        'taken': g.taken,
        'table': ctl.table.length,
        'showResult': ctl.showResult,
        'showScore': ctl.showScore,
        'showMenu': ctl.showMenu,
        'wrath': ctl.wrathOn,
        'triggered': g.lastRecord?.triggered ?? false,
        'history': g.history.length,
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
          if (ctl.showMenu) Positioned.fill(child: _menuOverlay(wide)),
          if (ctl.wrathOn) Positioned.fill(child: _WrathOverlay(key: ValueKey(ctl.wrathId), who: ctl.wrathWho, line: ctl.wrathLine, wide: wide)),
        ]),
      );
    });
  }

  // ---------------- Верхня панель ----------------
  Widget _topBar(BidGame g, bool wide) => Container(
        height: 58,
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
              GoldText(tr('brand'), display(wide ? 28 : 24, w: FontWeight.w800, height: 1.05)),
              Text(tr('chayxana'), style: ui(9, color: K.muted, w: FontWeight.w800, ls: 1.6)),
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
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: const RadialGradient(colors: [Color(0xFF3E2413), Color(0xFF1E1007)]),
            border: Border.all(color: K.gold, width: 1.5),
            boxShadow: [BoxShadow(color: K.gold.withValues(alpha: .25), blurRadius: 8)],
          ),
          child: Icon(icon, color: K.gold, size: 21),
        ),
      );

  // ---------------- HUD ----------------
  Widget _chip(String text, {Color? color, bool strong = false, Key? key}) => Container(
        key: key,
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
        decoration: BoxDecoration(
          color: strong ? (color ?? K.gold).withValues(alpha: .18) : const Color(0x66000000),
          borderRadius: BorderRadius.circular(99),
          border: Border.all(color: (color ?? K.gold).withValues(alpha: strong ? .85 : .35)),
        ),
        child: Text(text, style: ui(11.5, color: strong ? (color ?? K.goldLight) : K.ink, w: FontWeight.w800)),
      );

  Widget _hud(BidGame g, bool wide) {
    final down = g.phase == Phase.down;
    final lead = g.leadSuit ?? (ctl.table.isNotEmpty ? leadSuitOf(ctl.table.first.bone) : null);
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 7, 8, 0),
      child: Wrap(alignment: WrapAlignment.center, spacing: 6, runSpacing: 5, children: [
        _chip(ctl.phaseLabel(g.phase), strong: true, color: down ? _ember : (g.phase == Phase.hold7 ? const Color(0xFF7FD3C4) : K.gold)),
        _chip(tr('round', {'r': g.round}) + ' · ' + tilesN(g.n)),
        if (g.stage == Stage.playing || ctl.table.isNotEmpty) _chip(tr('trick', {'k': min(g.trickNo + (ctl.table.length == 4 ? 0 : 1), g.n), 'n': g.n})),
        if (lead != null) _chip(tr('suit', {'s': lead}), strong: true, color: const Color(0xFFFFD36B)),
        if (down) _chip(tr('countdownOn', {'k': g.n}), color: _ember),
      ]),
    );
  }

  // ---------------- Гравці ----------------
  Widget _badges(BidGame g, bool wide) {
    final size = wide ? 52.0 : 42.0;
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 7, 4, 3),
      child: Row(children: [
        for (var i = 0; i < 4; i++)
          Expanded(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Stack(clipBehavior: Clip.none, children: [
                ActiveRing(
                  size: size,
                  active: g.turn == i && (g.stage == Stage.bidding || g.stage == Stage.playing),
                  child: Container(
                    padding: const EdgeInsets.all(2.2),
                    decoration: const BoxDecoration(shape: BoxShape.circle, gradient: goldGradient),
                    child: FaceAvatar(botFaces[i], size: size - 4.5, ring: const Color(0xFF3A210E)),
                  ),
                ),
                if (g.dealer == i)
                  Positioned(
                    right: -4,
                    top: -3,
                    child: Container(
                      width: 17,
                      height: 17,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(shape: BoxShape.circle, color: const Color(0xFF7A2230), border: Border.all(color: K.goldLight)),
                      child: Text('D', style: ui(9, color: K.goldLight, w: FontWeight.w900)),
                    ),
                  ),
              ]),
              const SizedBox(height: 2),
              Text(ctl.names[i], maxLines: 1, overflow: TextOverflow.ellipsis, style: display(12, color: i == 0 ? K.goldLight : K.ink, w: FontWeight.w700)),
              Text(g.scores[i].toString(), style: display(15, color: g.scores[i] >= 100 ? _ember : K.gold, w: FontWeight.w800, height: 1.05)),
              _bidBadge(g, i, wide),
            ]),
          ),
      ]),
    );
  }

  Widget _bidBadge(BidGame g, int i, bool wide) {
    final b = g.bids[i];
    final st = ctl.status[i];
    final busted = b != null && b > 0 && g.taken[i] + g.hands[0].length < b && g.stage == Stage.playing;
    final made = b != null && b > 0 && g.taken[i] == b;
    final col = busted ? _crimson : (made ? const Color(0xFF5FE0A0) : K.gold);
    final bidTxt = b == null ? (st ?? '—') : (b == 0 ? tr('pas') : b.toString());
    final style = ui(wide ? 10.5 : 9.5, color: K.ink, w: FontWeight.w800, height: 1.25);
    return Container(
      margin: const EdgeInsets.only(top: 2),
      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
      decoration: BoxDecoration(
        color: busted ? const Color(0x66E0301E) : const Color(0xCC1E1007),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: col.withValues(alpha: b == null ? .3 : .8)),
      ),
      child: wide
          ? Text(tr('bidShort') + ': ' + bidTxt + ' · ' + tr('takenShort') + ': ' + g.taken[i].toString(), maxLines: 1, style: style)
          : Column(mainAxisSize: MainAxisSize.min, children: [
              Text(tr('bidShort') + ': ' + bidTxt, maxLines: 1, overflow: TextOverflow.ellipsis, style: style.copyWith(color: K.goldLight)),
              Text(tr('takenShort') + ': ' + g.taken[i].toString(), maxLines: 1, style: style),
            ]),
    );
  }

  // ---------------- Стіл ----------------
  Widget _table(BidGame g, bool wide) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1100),
        child: Container(
          margin: const EdgeInsets.fromLTRB(8, 4, 8, 4),
          padding: const EdgeInsets.all(6),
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
                  Positioned(
                      left: -4,
                      bottom: -6,
                      child: IgnorePointer(
                          child: AnimatedSwitcher(
                        duration: const Duration(milliseconds: 200),
                        child: ctl.wrathOn
                            ? SvgPicture.string(raminAngrySvg, key: const ValueKey('angry'), width: wide ? 130 : 88, height: (wide ? 130 : 88) * 1.25)
                            : Ramin(key: const ValueKey('calm'), width: wide ? 130 : 88),
                      ))),
                  Positioned(right: 10, bottom: 8, child: IgnorePointer(child: ArmuduGlass(size: wide ? 46 : 34))),
                  Positioned(top: 8, left: 0, right: 0, child: Center(child: _backsRow(g, 2, wide))),
                  Positioned(left: 6, top: 40, bottom: 40, child: Center(child: _backsCol(g, 1, wide))),
                  Positioned(right: 6, top: 40, bottom: 40, child: Center(child: _backsCol(g, 3, wide))),
                  Positioned(left: 10, top: 10, child: const DemoBadge(small: true)),
                  Positioned.fill(child: _trickArea(g, c.biggest, wide)),
                  if (ctl.ramin != null && !ctl.wrathOn)
                    Positioned(
                      left: wide ? 118 : 74,
                      bottom: wide ? 116 : 84,
                      child: IgnorePointer(child: SpeechBubble(ctl.ramin!, maxWidth: wide ? 270 : 200)),
                    ),
                  if (ctl.toast != null)
                    Positioned(
                      top: wide ? 56 : 44,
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

  Widget _backsRow(BidGame g, int p, bool wide) {
    final n = g.hands[p].length;
    final w = wide ? 22.0 : 15.0;
    return Row(mainAxisSize: MainAxisSize.min, children: [
      for (var i = 0; i < n; i++) Padding(padding: const EdgeInsets.symmetric(horizontal: 1.5), child: WoodBack(w: w, h: w * 1.35)),
    ]);
  }

  Widget _backsCol(BidGame g, int p, bool wide) {
    final n = g.hands[p].length;
    final w = wide ? 34.0 : 22.0;
    return Column(mainAxisSize: MainAxisSize.min, children: [
      for (var i = 0; i < n; i++) Padding(padding: const EdgeInsets.symmetric(vertical: 1), child: WoodBack(w: w, h: w * .62)),
    ]);
  }

  /// Взятка: 4 місця навколо центру, золоте кільце на кістці, що зараз виграє, політ до переможця.
  Widget _trickArea(BidGame g, Size sz, bool wide) {
    final u = wide ? 30.0 : 23.0;
    final cx = sz.width / 2, cy = sz.height / 2 - 4;
    final d = min(sz.width, sz.height) * (wide ? .24 : .26);
    Offset seatPos(int s) => switch (s) { 0 => Offset(cx, cy + d * .78), 1 => Offset(cx - d * 1.05, cy), 2 => Offset(cx, cy - d * .78), _ => Offset(cx + d * 1.05, cy) };
    Offset edge(int s) => switch (s) { 0 => Offset(cx, sz.height + 40), 1 => Offset(-60, cy), 2 => Offset(cx, -60), _ => Offset(sz.width + 60, cy) };
    final win = ctl.table.isEmpty ? -1 : winningIndex(ctl.table);
    final lead = ctl.table.isEmpty ? null : leadSuitOf(ctl.table.first.bone);
    return Stack(clipBehavior: Clip.none, children: [
      if (lead != null)
        Positioned(
          left: cx - 19,
          top: cy - 19,
          child: IgnorePointer(
            child: Container(
              width: 38,
              height: 38,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: const Color(0xCC1E1007),
                border: Border.all(color: const Color(0xFFFFD36B), width: 1.6),
                boxShadow: [BoxShadow(color: const Color(0xFFFFD36B).withValues(alpha: .4), blurRadius: 12)],
              ),
              child: Text(lead.toString(), style: display(19, color: K.goldLight, w: FontWeight.w800, height: 1)),
            ),
          ),
        ),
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

  // ---------------- Замовлення ----------------
  Widget _bidBar(BidGame g, double width, bool wide) {
    if (g.stage != Stage.bidding) {
      final txt = g.stage == Stage.playing
          ? (ctl.humanPlay
              ? (g.trick.isEmpty
                  ? tr('leadAny')
                  : (g.hands[0].any((t) => t.has(g.leadSuit!)) ? tr('mustFollow', {'s': g.leadSuit!}) : tr('noSuit', {'s': g.leadSuit!})))
              : tr('turnOf', {'name': ctl.names[g.turn]}))
          : tr('roundOver');
      return SizedBox(height: 30, child: Center(child: Text(txt, style: ui(12.5, color: ctl.humanPlay ? K.goldLight : K.muted, w: FontWeight.w800))));
    }
    if (!ctl.humanBid) {
      return SizedBox(height: 30, child: Center(child: Text(tr('bidOf', {'name': ctl.names[g.turn]}), style: ui(12.5, color: K.muted, w: FontWeight.w800))));
    }
    final count = g.n + 1;
    final bw = ((min(width, 640) - 24 - (count - 1) * 6) / count).clamp(36.0, 64.0);
    return Padding(
      padding: const EdgeInsets.fromLTRB(10, 2, 10, 4),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Text(tr('yourBid'), style: ui(12.5, color: K.goldLight, w: FontWeight.w800)),
        const SizedBox(height: 5),
        Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          for (var b = 0; b <= g.n; b++)
            Padding(
              padding: EdgeInsets.only(left: b == 0 ? 0 : 6),
              child: _BidButton(
                key: TestTargets.key('bid:' + b.toString()),
                label: b == 0 ? tr('pas') : b.toString(),
                width: b == 0 ? bw * 1.25 : bw,
                hinted: ctl.hintBid == b,
                pas: b == 0,
                onTap: () => ctl.humanBidTap(b),
              ),
            ),
        ]),
      ]),
    );
  }

  // ---------------- Рука ----------------
  Widget _hand(BidGame g, double width, bool wide) {
    final hand = g.hands[0];
    final legal = ctl.humanPlay ? {for (final t in g.legal(0)) t.id} : <String>{};
    final active = ctl.humanPlay;
    final n = max(hand.length, 1);
    final u = ((min(width, 760) - 20 - n * 10) / n).clamp(24.0, wide ? 46.0 : 40.0);
    return SizedBox(
      height: 2 * u + 26,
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
                    transform: Matrix4.translationValues(0, ctl.hintTile == t.id ? -16 : (legal.contains(t.id) ? -8 : 0), 0),
                    child: AnimatedOpacity(
                      duration: const Duration(milliseconds: 200),
                      opacity: active && !legal.contains(t.id) ? .38 : 1,
                      child: TileWidget(t.b, t.a,
                          u: u,
                          glow: ctl.hintTile == t.id ? .6 + .4 * pulse.value : (legal.contains(t.id) ? .4 + .35 * pulse.value : 0),
                          glowColor: ctl.hintTile == t.id ? const Color(0xFF5FE0A0) : K.gold),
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
    final title = ctl.humanBid ? tr('yourBid').split(':').first : (ctl.humanPlay ? tr('yourTurn') : (g.stage == Stage.bidding ? tr('bidOf', {'name': ctl.names[g.turn]}) : (g.stage == Stage.playing ? tr('turnOf', {'name': ctl.names[g.turn]}) : tr('roundOver'))));
    final b0 = g.bids[0];
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 0, 12, 8),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 760),
        child: Row(children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
              Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: display(16.5, color: (ctl.humanBid || ctl.humanPlay) ? K.goldLight : K.ink, w: FontWeight.w700)),
              Text(tr('bidShort') + ': ' + (b0 == null ? '—' : (b0 == 0 ? tr('pas') : b0.toString())) + ' · ' + tr('takenShort') + ': ' + g.taken[0].toString(),
                  style: ui(11.5, color: K.muted)),
            ]),
          ),
          _HintButton(key: TestTargets.key('btn:hint'), enabled: ctl.humanBid || ctl.humanPlay, onTap: ctl.hint),
        ]),
      ),
    );
  }

  // ---------------- Аркуші ----------------
  Widget _sheet({required Widget child, required bool wide, double maxW = 500}) => Container(
        color: const Color(0xA6000000),
        alignment: wide ? Alignment.center : Alignment.bottomCenter,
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
      );

  String _delta(int d) => d > 0 ? '+' + d.toString() : (d < 0 ? '−' + (-d).toString() : '0');

  Widget _countdownBanner() => Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          gradient: const LinearGradient(colors: [Color(0xFF8E1B2B), Color(0xFFB5491A), Color(0xFF8E1B2B)]),
          border: Border.all(color: K.goldLight, width: 1.4),
          boxShadow: [BoxShadow(color: _ember.withValues(alpha: .5), blurRadius: 18)],
        ),
        child: Row(children: [
          const Icon(Icons.local_fire_department_rounded, color: K.goldLight, size: 26),
          const SizedBox(width: 8),
          Expanded(child: Text(tr('countdown'), style: ui(14, color: const Color(0xFFFFF3D6), w: FontWeight.w900, height: 1.25))),
        ]),
      );

  Widget _resultOverlay(BidGame g, bool wide) {
    final r = g.lastRecord!;
    final over = g.stage == Stage.matchOver;
    final head = ui(10.5, color: K.muted, w: FontWeight.w800, ls: .6);
    final rows = Column(children: [
      Row(children: [
        Expanded(flex: 26, child: Text(tr('colPlayer').toUpperCase(), style: head)),
        Expanded(flex: 14, child: Text(tr('colBid').toUpperCase(), textAlign: TextAlign.center, style: head)),
        Expanded(flex: 14, child: Text(tr('colTaken').toUpperCase(), textAlign: TextAlign.center, style: head)),
        Expanded(flex: 26, child: Text(tr('colDelta').toUpperCase(), textAlign: TextAlign.center, style: head)),
        Expanded(flex: 14, child: Text(tr('colTotal').toUpperCase(), textAlign: TextAlign.right, style: head)),
      ]),
      const SizedBox(height: 6),
      for (var i = 0; i < 4; i++)
        Builder(builder: (_) {
          final d = r.deltas[i];
          final kind = resultKind(r.bids[i], r.taken[i]);
          final col = d < 0 ? const Color(0xFFFF7A6B) : (kind == 'exact' ? const Color(0xFF5FE0A0) : K.goldLight);
          return Container(
            margin: const EdgeInsets.only(bottom: 6),
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 7),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              color: d < 0 ? const Color(0x22E0301E) : (i == 0 ? K.gold.withValues(alpha: .1) : const Color(0x14FFFFFF)),
              border: Border.all(color: d < 0 ? const Color(0x66E0301E) : K.gold.withValues(alpha: i == 0 ? .45 : .12)),
            ),
            child: Row(children: [
              Expanded(flex: 26, child: Text(ctl.names[i], maxLines: 1, overflow: TextOverflow.ellipsis, style: ui(13, w: FontWeight.w800))),
              Expanded(flex: 14, child: Text(r.bids[i] == 0 ? tr('pas') : r.bids[i].toString(), textAlign: TextAlign.center, style: display(15, color: K.ink, w: FontWeight.w800))),
              Expanded(flex: 14, child: Text(r.taken[i].toString(), textAlign: TextAlign.center, style: display(15, color: K.ink, w: FontWeight.w800))),
              Expanded(
                flex: 26,
                child: Column(children: [
                  Text(_delta(d), style: display(16, color: col, w: FontWeight.w800, height: 1.05)),
                  Text(tr('k_' + kind), maxLines: 1, overflow: TextOverflow.ellipsis, style: ui(9.5, color: col.withValues(alpha: .85), w: FontWeight.w800)),
                ]),
              ),
              Expanded(flex: 14, child: Text(r.totals[i].toString(), textAlign: TextAlign.right, style: display(16, color: r.totals[i] >= 100 ? _ember : K.goldLight, w: FontWeight.w800))),
            ]),
          );
        }),
    ]);
    final title = Column(children: [
      Text(tr('round', {'r': r.round}) + ' · ' + tilesN(r.n) + ' · ' + ctl.phaseLabel(r.phase) + ' · ' + tr('perTrick', {'p': pointsPerTrick(r.n)}),
          textAlign: TextAlign.center, style: ui(12, color: K.muted, w: FontWeight.w800)),
    ]);
    if (over) {
      final ws = g.winners;
      final who = ws.length > 1 ? tr('draw', {'name': ws.map((w) => ctl.names[w]).join(', ')}) : (ws.first == 0 ? tr('youWon') : tr('winnerIs', {'name': ctl.names[ws.first]}));
      final order = [0, 1, 2, 3]..sort((a, b) => g.scores[b] - g.scores[a]);
      return Stack(children: [
        _sheet(
          wide: wide,
          child: Column(children: [
            SvgPicture.string(trophySvg, width: 70, height: 70),
            const SizedBox(height: 4),
            GoldText(who, display(25, w: FontWeight.w800)),
            const SizedBox(height: 8),
            title,
            const SizedBox(height: 8),
            rows,
            const SizedBox(height: 8),
            Align(alignment: Alignment.centerLeft, child: Text(tr('matchSummary'), style: ui(11, color: K.muted, w: FontWeight.w800, ls: 1))),
            const SizedBox(height: 6),
            for (final (k, p) in order.indexed)
              Padding(
                padding: const EdgeInsets.only(bottom: 5),
                child: Row(children: [
                  SizedBox(width: 22, child: Text((k + 1).toString(), style: display(15, color: K.gold, w: FontWeight.w800))),
                  Expanded(child: Text(ctl.names[p], style: ui(14, w: FontWeight.w800))),
                  Text(g.scores[p].toString(), style: display(17, color: ws.contains(p) ? K.goldLight : K.ink, w: FontWeight.w800)),
                ]),
              ),
            const SizedBox(height: 10),
            Row(children: [
              Expanded(child: TeaButton(tr('again'), key: TestTargets.key('btn:again'), primary: true, onTap: () => ctl.startMatch(botNames: ctl.customNames))),
              const SizedBox(width: 10),
              Expanded(
                  child: TeaButton(tr('menu'), key: TestTargets.key('btn:menu'), onTap: () {
                ctl.leave();
                widget.onMenu();
              })),
            ]),
          ]),
        ),
        if (ws.contains(0)) const Positioned.fill(child: IgnorePointer(child: Confetti())),
      ]);
    }
    return _sheet(
      wide: wide,
      child: Column(children: [
        GoldText(tr('roundEnd'), display(25, w: FontWeight.w800)),
        const SizedBox(height: 4),
        title,
        const SizedBox(height: 10),
        if (r.triggered) _countdownBanner(),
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
      return Expanded(
        flex: 10,
        child: Column(children: [
          Text((r.bids[p] == 0 ? tr('pas') : r.bids[p].toString()) + '/' + r.taken[p].toString(), style: ui(10.5, color: K.muted, w: FontWeight.w700)),
          Text(_delta(d), style: ui(12.5, color: d < 0 ? const Color(0xFFFF7A6B) : (resultKind(r.bids[p], r.taken[p]) == 'exact' ? const Color(0xFF5FE0A0) : K.goldLight), w: FontWeight.w900)),
          Text(r.totals[p].toString(), style: display(12.5, color: r.totals[p] >= 100 ? _ember : K.ink, w: FontWeight.w800)),
        ]),
      );
    }

    return _sheet(
      wide: wide,
      maxW: 620,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Center(child: GoldText(tr('scoreboard'), display(24, w: FontWeight.w800))),
        const SizedBox(height: 2),
        Center(child: Text(tr('sbHint'), style: ui(11, color: K.muted))),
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
              color: r.phase == Phase.down ? const Color(0x22FF8A3A) : const Color(0x12FFFFFF),
              borderRadius: BorderRadius.circular(9),
              border: r.triggered ? Border.all(color: _ember, width: 1.2) : null,
            ),
            child: Row(children: [
              Expanded(
                flex: 9,
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(r.round.toString(), style: display(13, color: K.gold, w: FontWeight.w800)),
                  Text((r.phase == Phase.down ? '↓' : (r.phase == Phase.up ? '↑' : '=')) + ' ' + tilesN(r.n), style: ui(9.5, color: K.muted, w: FontWeight.w800)),
                ]),
              ),
              for (var p = 0; p < 4; p++) cell(r, p),
            ]),
          ),
          if (r.triggered)
            Padding(
              padding: const EdgeInsets.only(bottom: 5),
              child: Text('🔥 ' + tr('countdown'), textAlign: TextAlign.center, style: ui(11, color: _ember, w: FontWeight.w900)),
            ),
        ],
        const SizedBox(height: 10),
        TeaButton(tr('close'), key: TestTargets.key('btn:close-score'), primary: true, onTap: () => setState(() => ctl.showScore = false)),
      ]),
    );
  }

  Widget _menuOverlay(bool wide) => _sheet(
        wide: wide,
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Center(child: GoldText(tr('menu'), display(24, w: FontWeight.w800))),
          const SizedBox(height: 12),
          FieldLabel(tr('language')),
          const LangSeg(),
          const SizedBox(height: 10),
          TeaToggle(
              value: soundOn,
              onChanged: (v) => setState(() => soundOn = v),
              label: Text(tr('sound'), style: ui(14, w: FontWeight.w700))),
          const SizedBox(height: 14),
          TeaButton(tr('rules'), icon: Icons.menu_book_rounded, onTap: () {
            ctl.showMenu = false;
            ctl.leave();
            widget.onRules();
          }),
          FieldLabel(tr('demoInGame')),
          TeaButton(tr('demoJump'), key: TestTargets.key('btn:demo-in'), icon: Icons.fast_forward_rounded, onTap: () => ctl.startMatch(botNames: ctl.customNames, demo: true)),
          const SizedBox(height: 8),
          TeaButton(tr('demoWrath'), key: TestTargets.key('btn:wrath-in'), icon: Icons.local_fire_department_rounded, onTap: () {
            setState(() => ctl.showMenu = false);
            ctl.triggerWrath([0], preview: true);
          }),
          const SizedBox(height: 16),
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

class _HintButton extends StatelessWidget {
  final bool enabled;
  final VoidCallback onTap;
  const _HintButton({super.key, required this.enabled, required this.onTap});
  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: enabled ? onTap : null,
        child: Opacity(
          opacity: enabled ? 1 : .5,
          child: Container(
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
              Text(tr('hint'), style: display(14, color: K.ink, w: FontWeight.w700)),
            ]),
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
