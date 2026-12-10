import 'dart:math';
import 'package:flame/game.dart' show GameWidget;
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../../engine/rules.dart';
import '../../engine/rules.dart' as r;
import '../../game/board_game.dart';
import '../../game/controller.dart';
import '../../util/test_targets.dart';
import '../../util/web_bridge.dart';
import '../characters.dart';
import '../painters.dart';
import '../theme.dart';
import '../widgets.dart';

class GameScreen extends StatefulWidget {
  final GameController ctl;
  final VoidCallback onMenu;
  const GameScreen({super.key, required this.ctl, required this.onMenu});
  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> with TickerProviderStateMixin {
  GameController get ctl => widget.ctl;
  late final BoardGame board = BoardGame(ctl);
  late final AnimationController pulse = AnimationController(vsync: this, duration: const Duration(milliseconds: 1100))..repeat(reverse: true);
  final boardKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    ctl.addListener(_changed);
    TestTargets.extra = _export;
  }

  @override
  void dispose() {
    ctl.removeListener(_changed);
    if (TestTargets.extra == _export) TestTargets.extra = null;
    pulse.dispose();
    super.dispose();
  }

  void _changed() {
    if (mounted) setState(() {});
  }

  Map<String, Object> _export() {
    final s = ctl.state;
    if (s == null || !mounted) return {};
    final ro = boardKey.currentContext?.findRenderObject();
    var ghosts = <Map<String, Object>>[];
    if (ro is RenderBox && ro.attached) {
      final o = ro.localToGlobal(Offset.zero);
      ghosts = [
        for (final g in board.ghostCenters()) {'side': g['side']!, 'x': (g['x'] as double) + o.dx, 'y': (g['y'] as double) + o.dy}
      ];
    }
    return {
      'state': {
        'turn': s.turn,
        'status': s.status.name,
        'human': ctl.humanTurn,
        'round': s.round,
        'showResult': ctl.showResult,
        'legal': [for (final m in r.legalMoves(s, 0)) '${m.tileId}|${m.side}'],
        'selected': ctl.selected?.tile.id ?? '',
        'scores': s.scores,
        'chain': s.played.length,
      },
      'ghosts': ghosts,
    };
  }

  @override
  Widget build(BuildContext context) {
    final s = ctl.state!;
    return LayoutBuilder(builder: (context, c) {
      final wide = c.maxWidth >= 760;
      return WoodBackground(
        child: Stack(children: [
          Positioned.fill(
            child: SafeArea(
              child: Column(children: [
                _topBar(s, wide),
                _badges(s, wide),
                Expanded(child: _table(s, wide)),
                _hand(s, c.maxWidth, wide),
                _bottomRow(s, wide),
              ]),
            ),
          ),
          if (ctl.showResult) Positioned.fill(child: _resultOverlay(s, wide)),
          if (ctl.showExit) Positioned.fill(child: _exitOverlay()),
        ]),
      );
    });
  }

  // ---------------- Верхня панель ----------------
  Widget _topBar(MatchState s, bool wide) => Container(
        height: 60,
        padding: const EdgeInsets.symmetric(horizontal: 10),
        decoration: BoxDecoration(
          gradient: const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFF4A2A15), Color(0xFF2A170B)]),
          border: Border(bottom: BorderSide(color: K.gold.withValues(alpha: .7), width: 1.5)),
          boxShadow: const [BoxShadow(color: Color(0xAA000000), blurRadius: 12, offset: Offset(0, 4))],
        ),
        child: Stack(alignment: Alignment.center, children: [
          Positioned.fill(child: CustomPaint(painter: _CarvePainter())),
          Row(children: [
            _goldRound(Icons.menu_rounded, 'btn:exit', () => setState(() => ctl.showExit = true)),
            const Spacer(),
            _goldRound(soundOn ? Icons.volume_up_rounded : Icons.volume_off_rounded, 'btn:sound', () {
              setState(() => soundOn = !soundOn);
              clickSound();
            }),
          ]),
          Column(mainAxisAlignment: MainAxisAlignment.center, children: [
            GoldText('Стратегія', display(wide ? 30 : 27, w: FontWeight.w800, height: 1.05)),
            Text('Раунд ${s.round} · ${modeNames[s.config.mode]} · до ${s.config.targetScore}', style: ui(10.5, color: K.muted, w: FontWeight.w700)),
          ]),
        ]),
      );

  Widget _goldRound(IconData icon, String key, VoidCallback onTap) => GestureDetector(
        key: TestTargets.key(key),
        onTap: onTap,
        child: Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: const RadialGradient(colors: [Color(0xFF3E2413), Color(0xFF1E1007)]),
            border: Border.all(color: K.gold, width: 1.6),
            boxShadow: [BoxShadow(color: K.gold.withValues(alpha: .25), blurRadius: 8)],
          ),
          child: Icon(icon, color: K.gold, size: 22),
        ),
      );

  // ---------------- Бейджі гравців ----------------
  Widget _badges(MatchState s, bool wide) {
    final size = wide ? 58.0 : 50.0;
    return Padding(
      padding: const EdgeInsets.fromLTRB(6, 8, 6, 4),
      child: Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
        for (var i = 0; i < 4; i++)
          Expanded(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              ActiveRing(
                size: size,
                active: s.turn == i && s.status == Status.playing,
                child: Container(
                  padding: const EdgeInsets.all(2.5),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: goldGradient,
                    boxShadow: const [BoxShadow(color: Color(0xAA000000), blurRadius: 8, offset: Offset(0, 3))],
                  ),
                  child: FaceAvatar(botFaces[i], size: size - 5, ring: const Color(0xFF3A210E)),
                ),
              ),
              Container(
                margin: const EdgeInsets.only(top: 2),
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
                decoration: BoxDecoration(
                  color: const Color(0xCC1E1007),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: K.gold.withValues(alpha: s.turn == i ? .9 : .35)),
                ),
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  Text(
                      ctl.names[i] + (s.config.teams ? (i % 2 == 0 ? ' · А' : ' · Б') : ''),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: display(12.5, color: i == 0 ? K.goldLight : K.ink, w: FontWeight.w700)),
                  Text('${s.scores[s.sideOf(i)]}', style: display(16, color: K.gold, w: FontWeight.w800, height: 1.1)),
                ]),
              ),
            ]),
          ),
      ]),
    );
  }

  // ---------------- Стіл ----------------
  Widget _table(MatchState s, bool wide) {
    final side = wide ? 74.0 : 46.0;
    final top = wide ? 62.0 : 48.0;
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1180),
        child: Container(
          margin: const EdgeInsets.fromLTRB(8, 4, 8, 6),
          padding: const EdgeInsets.all(7),
          decoration: tableFrame(),
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(19),
              border: Border.all(color: K.gold.withValues(alpha: .65), width: 1.4),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(18),
              child: Stack(children: [
                Positioned.fill(child: RepaintBoundary(child: CustomPaint(painter: CarpetPainter()))),
                const Positioned.fill(child: LampGlow()),
                // Рамін під кістками — щоб не закривав гру
                Positioned(
                    left: -4,
                    bottom: -6,
                    child: IgnorePointer(child: Opacity(opacity: .97, child: Ramin(width: wide ? 130 : 96)))),
                Positioned(
                  left: side,
                  right: side,
                  top: top,
                  bottom: 6,
                  child: GameWidget(key: boardKey, game: board),
                ),
                if (s.center == null)
                  Positioned.fill(
                    child: IgnorePointer(
                      child: Center(
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                          decoration: BoxDecoration(color: const Color(0x99000000), borderRadius: BorderRadius.circular(99)),
                          child: Text(
                              s.forcedOpening != null ? 'Перший хід: дубль ${s.forcedOpening!.replaceAll('-', ':')}' : 'Перший хід — будь-якою кісткою',
                              style: ui(13, w: FontWeight.w700, color: K.goldLight)),
                        ),
                      ),
                    ),
                  ),
                // руки суперників (дерев'яні сорочки)
                Positioned(top: 8, left: 0, right: 0, child: Center(child: _backsRow(s, 2, wide))),
                Positioned(left: 6, top: top, bottom: 70, child: Center(child: _backsCol(s, 1, wide))),
                Positioned(right: 6, top: top, bottom: 70, child: Center(child: _backsCol(s, 3, wide))),
                Positioned(left: 10, top: 10, child: const DemoBadge(small: true)),
                Positioned(right: 10, top: 10, child: _spectators()),
                if (ctl.ramin != null)
                  Positioned(
                    left: wide ? 120 : 82,
                    bottom: wide ? 120 : 92,
                    child: IgnorePointer(child: SpeechBubble(ctl.ramin!, maxWidth: wide ? 260 : 190)),
                  ),
                Positioned(right: 10, bottom: 10, child: _timer(s, wide)),
                if (s.center != null)
                  Positioned(
                    bottom: 10,
                    left: 0,
                    right: 0,
                    child: IgnorePointer(
                      child: Center(
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                          decoration: BoxDecoration(color: const Color(0x88000000), borderRadius: BorderRadius.circular(99)),
                          child: Text.rich(TextSpan(children: [
                            const TextSpan(text: 'Кінці: '),
                            TextSpan(text: '${s.leftEnd} · ${s.rightEnd}', style: ui(12.5, color: K.goldLight, w: FontWeight.w800)),
                            if (s.roundMultiplier > 1) TextSpan(text: '  ×${s.roundMultiplier}', style: ui(12, color: K.gold, w: FontWeight.w800)),
                          ]), style: ui(11.5, color: K.muted, w: FontWeight.w700)),
                        ),
                      ),
                    ),
                  ),
                if (ctl.toast != null)
                  Positioned(
                    top: top + 4,
                    left: 12,
                    right: 12,
                    child: IgnorePointer(
                      child: Center(
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                          decoration: BoxDecoration(
                            color: const Color(0xD91A0E07),
                            borderRadius: BorderRadius.circular(99),
                            border: Border.all(color: K.gold.withValues(alpha: .45)),
                          ),
                          child: Text(ctl.toast!, textAlign: TextAlign.center, style: ui(12.5, w: FontWeight.w700)),
                        ),
                      ),
                    ),
                  ),
              ]),
            ),
          ),
        ),
      ),
    );
  }

  Widget _status(int p) {
    final t = ctl.status[p];
    if (t == null) return const SizedBox(height: 16);
    final pass = t.startsWith('пас');
    return Container(
      margin: const EdgeInsets.all(2),
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 1.5),
      decoration: BoxDecoration(
        color: pass ? const Color(0xCC5E0A17) : const Color(0xCC1E1007),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: K.gold.withValues(alpha: .5)),
      ),
      child: Text(t, style: ui(10, color: pass ? const Color(0xFFFFC9C0) : K.goldLight, w: FontWeight.w800)),
    );
  }

  Widget _backsRow(MatchState s, int p, bool wide) {
    final n = s.players[p].hand.length;
    final w = wide ? 26.0 : 20.0;
    return Column(mainAxisSize: MainAxisSize.min, children: [
      Row(mainAxisSize: MainAxisSize.min, children: [
        for (var i = 0; i < n; i++) Padding(padding: const EdgeInsets.symmetric(horizontal: 1.5), child: WoodBack(w: w, h: w * 1.35)),
      ]),
      _status(p),
    ]);
  }

  Widget _backsCol(MatchState s, int p, bool wide) {
    final n = s.players[p].hand.length;
    final w = wide ? 40.0 : 30.0;
    return Column(mainAxisSize: MainAxisSize.min, children: [
      for (var i = 0; i < n; i++) Padding(padding: const EdgeInsets.symmetric(vertical: 1), child: WoodBack(w: w, h: w * .62)),
      _status(p),
    ]);
  }

  Widget _spectators() => Container(
        padding: const EdgeInsets.fromLTRB(7, 3, 3, 3),
        decoration: BoxDecoration(color: const Color(0x88000000), borderRadius: BorderRadius.circular(99), border: Border.all(color: K.gold.withValues(alpha: .3))),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          const Icon(Icons.visibility_outlined, size: 13, color: K.gold),
          const SizedBox(width: 4),
          for (var i = 0; i < spectators.length; i++)
            Stack(clipBehavior: Clip.none, children: [
              Padding(padding: const EdgeInsets.only(left: 2), child: FaceAvatar(spectators[i].$2, size: 22, ring: K.gold.withValues(alpha: .5))),
              if (ctl.reactIndex == i && ctl.reactSeq > 0) _Reaction(key: ValueKey(ctl.reactSeq), icon: ctl.reactIcon),
            ]),
        ]),
      );

  Widget _timer(MatchState s, bool wide) {
    final sz = wide ? 66.0 : 56.0;
    final on = ctl.timerOn;
    final frac = on ? ctl.timeLeft / GameController.turnSeconds : 1.0;
    final warn = on && ctl.timeLeft < 5;
    return Opacity(
      opacity: on ? 1 : .55,
      child: SizedBox(
        width: sz,
        height: sz,
        child: CustomPaint(
          painter: _TimerPainter(frac, warn),
          child: Center(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Icon(Icons.hourglass_bottom_rounded, size: sz * .2, color: K.gold),
              Text(on ? '${ctl.timeLeft.ceil()}' : '${GameController.turnSeconds}',
                  style: display(sz * .32, color: warn ? K.danger : K.goldLight, w: FontWeight.w800, height: 1)),
            ]),
          ),
        ),
      ),
    );
  }

  // ---------------- Рука ----------------
  Widget _hand(MatchState s, double width, bool wide) {
    final hand = s.players[0].hand;
    final moves = ctl.humanTurn ? r.legalMoves(s, 0) : const <Move>[];
    final legal = {for (final m in moves) m.tileId};
    final n = max(hand.length, 1);
    final u = ((min(width, 820) - 20 - n * 10) / n).clamp(24.0, wide ? 50.0 : 46.0);
    return SizedBox(
      height: 2 * u + 30,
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
                  key: TestTargets.key('hand:${t.id}'),
                  onTap: () => ctl.tapHandTile(t),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 220),
                    curve: Curves.easeOutBack,
                    transform: Matrix4.translationValues(
                        0, ctl.selected?.tile.id == t.id ? -18 : (ctl.hintMove?.tileId == t.id ? -14 : (legal.contains(t.id) ? -7 : 0)), 0),
                    child: AnimatedOpacity(
                      duration: const Duration(milliseconds: 200),
                      opacity: moves.isNotEmpty && !legal.contains(t.id) ? .5 : 1,
                      child: TileWidget(t.a, t.b,
                          u: u,
                          glow: ctl.hintMove?.tileId == t.id
                              ? .6 + .4 * pulse.value
                              : ctl.selected?.tile.id == t.id
                                  ? 1
                                  : legal.contains(t.id)
                                      ? .45 + .35 * pulse.value
                                      : 0,
                          glowColor: ctl.hintMove?.tileId == t.id ? const Color(0xFF5FE0A0) : K.gold),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _bottomRow(MatchState s, bool wide) {
    final my = handPips(s.players[0].hand);
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 0, 12, 10),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 820),
        child: Row(children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
              Text(ctl.humanTurn ? 'Ваш хід' : (s.status == Status.playing ? 'Хід: ${ctl.names[s.turn]}' : 'Раунд завершено'),
                  style: display(17, color: ctl.humanTurn ? K.goldLight : K.ink, w: FontWeight.w700)),
              Text('очок на руці: $my${ctl.status[0] != null ? ' · ${ctl.status[0]}' : ''}', style: ui(11.5, color: K.muted)),
            ]),
          ),
          _HintButton(
            key: TestTargets.key('btn:hint'),
            enabled: ctl.humanTurn,
            onTap: ctl.hint,
          ),
        ]),
      ),
    );
  }

  // ---------------- Підсумки ----------------
  Widget _sheet({required Widget child, required bool wide}) => Container(
        color: const Color(0xA6000000),
        alignment: wide ? Alignment.center : Alignment.bottomCenter,
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: 1),
          duration: const Duration(milliseconds: 380),
          curve: Curves.easeOutCubic,
          builder: (_, v, ch) => Transform.translate(offset: Offset(0, (1 - v) * 60), child: Opacity(opacity: v, child: ch)),
          child: Container(
            constraints: BoxConstraints(maxWidth: 480, maxHeight: MediaQuery.of(context).size.height * .9),
            margin: EdgeInsets.only(bottom: wide ? 0 : 0),
            decoration: BoxDecoration(
              gradient: const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFF3A2112), Color(0xFF1C0F07)]),
              borderRadius: wide ? BorderRadius.circular(24) : const BorderRadius.vertical(top: Radius.circular(24)),
              border: Border.all(color: K.gold.withValues(alpha: .7), width: 1.5),
              boxShadow: const [BoxShadow(color: Color(0xCC000000), blurRadius: 40)],
            ),
            child: Material(type: MaterialType.transparency, child: SingleChildScrollView(padding: const EdgeInsets.fromLTRB(18, 20, 18, 22), child: child)),
          ),
        ),
      );

  Widget _resultOverlay(MatchState s, bool wide) {
    final rr = s.roundResult!;
    final over = s.status == Status.matchOver;
    final title = rr.kind == 'domino' ? 'Доміно!' : rr.tie ? 'Риба: нічия' : 'Риба!';
    String sub;
    if (rr.tie) {
      sub = 'Очок порівну, ніхто не отримує очок.';
    } else {
      final who = ctl.sideLabel(rr.winnerSide!);
      sub = '$who ${rr.winnerSide == 0 && !s.config.teams ? 'отримуєте' : 'отримує'} +${rr.points}${rr.multiplier > 1 ? ' (×${rr.multiplier}, ризикована роздача)' : ''}';
      if (rr.kind == 'blocked') sub = 'Гру заблоковано. Найменше очок на руках: $who. $sub';
    }
    final totals = Column(children: [
      for (var sd = 0; sd < s.scores.length; sd++)
        Padding(
          padding: const EdgeInsets.only(bottom: 7),
          child: Row(children: [
            SizedBox(width: 118, child: Text(ctl.sideLabel(sd), maxLines: 1, overflow: TextOverflow.ellipsis, style: ui(13, w: FontWeight.w700))),
            Expanded(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(99),
                child: TweenAnimationBuilder<double>(
                  tween: Tween(begin: 0, end: min(1, s.scores[sd] / s.config.targetScore)),
                  duration: const Duration(milliseconds: 700),
                  builder: (_, v, __) => LinearProgressIndicator(
                      value: v, minHeight: 8, backgroundColor: const Color(0x22FFFFFF), valueColor: const AlwaysStoppedAnimation(K.gold)),
                ),
              ),
            ),
            SizedBox(width: 44, child: Text('${s.scores[sd]}', textAlign: TextAlign.right, style: display(15, w: FontWeight.w800, color: K.goldLight))),
          ]),
        ),
    ]);
    if (over) {
      final won = s.winnerSide == 0;
      final who = s.config.teams ? (won ? 'Перемогла ваша команда!' : 'Перемогла команда суперників') : (won ? 'Ви перемогли!' : 'Переможець: ${ctl.names[s.winnerSide!]}');
      return Stack(children: [
        _sheet(
          wide: wide,
          child: Column(children: [
            SvgPicture.string(trophySvg, width: 76, height: 76),
            const SizedBox(height: 6),
            GoldText(who, display(26, w: FontWeight.w800)),
            const SizedBox(height: 8),
            Text('Останній раунд: $title $sub', textAlign: TextAlign.center, style: ui(13.5, color: K.ink, height: 1.4)),
            if (ctl.lastPayout != null && ctl.settings.bet > 0) ...[
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(99),
                  color: (ctl.lastPayout! > 0 ? K.ok : K.danger).withValues(alpha: .14),
                ),
                child: Text('${ctl.lastPayout! > 0 ? '+' : '−'}${ctl.lastPayout!.abs()} фішок',
                    style: ui(17, w: FontWeight.w800, color: ctl.lastPayout! > 0 ? K.ok : K.danger)),
              ),
            ],
            const SizedBox(height: 14),
            Align(alignment: Alignment.centerLeft, child: Text('ПІДСУМОК МАТЧУ', style: ui(11.5, color: K.muted, w: FontWeight.w800, ls: 1.2))),
            const SizedBox(height: 8),
            totals,
            const SizedBox(height: 12),
            Row(children: [
              Expanded(child: TeaButton('Ще партія', key: TestTargets.key('btn:again'), primary: true, onTap: () => ctl.startMatch(ctl.settings, botNames: ctl.names.sublist(1)))),
              const SizedBox(width: 10),
              Expanded(
                  child: TeaButton('Меню', key: TestTargets.key('btn:menu'), onTap: () {
                ctl.leave();
                widget.onMenu();
              })),
            ]),
          ]),
        ),
        if (won) const Positioned.fill(child: Confetti()),
      ]);
    }
    return _sheet(
      wide: wide,
      child: Column(children: [
        Icon(rr.kind == 'domino' ? Icons.auto_awesome : Icons.set_meal_rounded, color: K.gold, size: 38),
        GoldText(title, display(28, w: FontWeight.w800)),
        const SizedBox(height: 6),
        Text(sub, textAlign: TextAlign.center, style: ui(13.5, height: 1.4)),
        if (rr.note == 'lastSeven')
          Container(
            margin: const EdgeInsets.only(top: 8),
            padding: const EdgeInsets.all(9),
            decoration: BoxDecoration(color: K.gold.withValues(alpha: .1), borderRadius: BorderRadius.circular(10), border: Border.all(color: K.gold.withValues(alpha: .4))),
            child: Text('Правило «останніх семи»: до цілі ≤ 7 очок, тож «риба» не зараховується. Потрібне «доміно».',
                style: ui(12.5, color: K.goldLight, height: 1.35)),
          ),
        const SizedBox(height: 12),
        for (var i = 0; i < 4; i++)
          Container(
            margin: const EdgeInsets.only(bottom: 6),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              color: rr.winnerPlayer == i ? K.gold.withValues(alpha: .13) : const Color(0x1AFFFFFF),
              border: Border.all(color: rr.winnerPlayer == i ? K.gold.withValues(alpha: .6) : Colors.transparent),
            ),
            child: Row(children: [
              SizedBox(width: 80, child: Text(ctl.names[i], maxLines: 1, overflow: TextOverflow.ellipsis, style: ui(13, w: FontWeight.w800))),
              Expanded(
                child: rr.hands[i].isEmpty
                    ? Text('чисто', style: ui(12, color: K.ok, w: FontWeight.w800))
                    : Wrap(spacing: 4, runSpacing: 4, children: [for (final t in rr.hands[i]) TileWidget(t.a, t.b, u: 11)]),
              ),
              SizedBox(width: 34, child: Text('${rr.playerPips[i]}', textAlign: TextAlign.right, style: display(15, w: FontWeight.w800))),
            ]),
          ),
        const SizedBox(height: 8),
        Align(alignment: Alignment.centerLeft, child: Text('РАХУНОК · ГРА ДО ${s.config.targetScore}', style: ui(11.5, color: K.muted, w: FontWeight.w800, ls: 1.2))),
        const SizedBox(height: 8),
        totals,
        const SizedBox(height: 10),
        SizedBox(width: double.infinity, child: TeaButton('Наступний раунд', key: TestTargets.key('btn:next'), primary: true, big: true, onTap: ctl.nextRound)),
      ]),
    );
  }

  Widget _exitOverlay() => _sheet(
        wide: MediaQuery.of(context).size.width >= 760,
        child: Column(children: [
          GoldText('Вийти з гри?', display(24, w: FontWeight.w800)),
          const SizedBox(height: 8),
          Text('Прогрес цієї партії буде втрачено.', style: ui(14, color: K.muted)),
          const SizedBox(height: 16),
          Row(children: [
            Expanded(child: TeaButton('Грати далі', key: TestTargets.key('btn:stay'), onTap: () => setState(() => ctl.showExit = false))),
            const SizedBox(width: 10),
            Expanded(
                child: TeaButton('Вийти в меню', key: TestTargets.key('btn:leave'), primary: true, onTap: () {
              ctl.leave();
              widget.onMenu();
            })),
          ]),
        ]),
      );
}

class _Reaction extends StatelessWidget {
  final IconData icon;
  const _Reaction({super.key, required this.icon});
  @override
  Widget build(BuildContext context) => Positioned(
        left: 2,
        top: -4,
        child: IgnorePointer(
          child: TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: 1),
            duration: const Duration(milliseconds: 1500),
            builder: (_, v, __) => Opacity(
              opacity: v < .8 ? 1 : (1 - v) * 5,
              child: Transform.translate(offset: Offset(0, -34 * v), child: Icon(icon, size: 17, color: K.goldLight, shadows: const [Shadow(blurRadius: 6)])),
            ),
          ),
        ),
      );
}

class _TimerPainter extends CustomPainter {
  final double frac;
  final bool warn;
  _TimerPainter(this.frac, this.warn);
  @override
  void paint(Canvas canvas, Size s) {
    final c = s.center(Offset.zero);
    final rad = s.width / 2;
    canvas.drawCircle(c, rad, Paint()..shader = const RadialGradient(colors: [Color(0xFF3E2413), Color(0xFF140A04)]).createShader(Offset.zero & s));
    canvas.drawCircle(
        c,
        rad - 1,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..shader = goldGradient.createShader(Offset.zero & s));
    canvas.drawArc(
        Rect.fromCircle(center: c, radius: rad - 6),
        -pi / 2,
        2 * pi * frac,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3.5
          ..strokeCap = StrokeCap.round
          ..color = warn ? K.danger : K.gold);
  }

  @override
  bool shouldRepaint(_TimerPainter o) => o.frac != frac || o.warn != warn;
}

/// Різьблений орнамент на верхній панелі
class _CarvePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size s) {
    final p = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = K.gold.withValues(alpha: .35);
    for (final x in [62.0, s.width - 62]) {
      final dir = x < s.width / 2 ? 1 : -1;
      for (var i = 0; i < 3; i++) {
        final path = Path()
          ..moveTo(x, s.height / 2)
          ..quadraticBezierTo(x + dir * (20 + i * 10), s.height * (.1 + i * .05), x + dir * (44 + i * 14), s.height / 2)
          ..quadraticBezierTo(x + dir * (20 + i * 10), s.height * (.9 - i * .05), x, s.height / 2);
        canvas.drawPath(path, p);
      }
    }
    canvas.drawPath(starPath(Offset(s.width / 2, s.height - 1), 6, 3, 8), Paint()..color = K.gold);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Орнаментальна кнопка «Підказка Раміна −5»
class _HintButton extends StatefulWidget {
  final bool enabled;
  final VoidCallback onTap;
  const _HintButton({super.key, required this.enabled, required this.onTap});
  @override
  State<_HintButton> createState() => _HintButtonState();
}

class _HintButtonState extends State<_HintButton> {
  bool down = false;
  @override
  Widget build(BuildContext context) => GestureDetector(
        onTapDown: (_) => setState(() => down = true),
        onTapUp: (_) => setState(() => down = false),
        onTapCancel: () => setState(() => down = false),
        onTap: widget.enabled ? widget.onTap : null,
        child: AnimatedScale(
          scale: down ? .95 : 1,
          duration: const Duration(milliseconds: 90),
          child: Opacity(
            opacity: widget.enabled ? 1 : .55,
            child: CustomPaint(
              painter: _OrnateFrame(),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 9),
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  Text('Підказка Раміна', style: display(15, color: K.ink, w: FontWeight.w700, height: 1.1)),
                  Text('−5', style: display(15, color: K.goldLight, w: FontWeight.w800, height: 1.15)),
                ]),
              ),
            ),
          ),
        ),
      );
}

class _OrnateFrame extends CustomPainter {
  @override
  void paint(Canvas canvas, Size s) {
    final r = Offset.zero & s;
    final path = Path()
      ..moveTo(12, 0)
      ..lineTo(s.width - 12, 0)
      ..quadraticBezierTo(s.width - 4, 6, s.width, s.height / 2)
      ..quadraticBezierTo(s.width - 4, s.height - 6, s.width - 12, s.height)
      ..lineTo(12, s.height)
      ..quadraticBezierTo(4, s.height - 6, 0, s.height / 2)
      ..quadraticBezierTo(4, 6, 12, 0)
      ..close();
    canvas.drawShadow(path, Colors.black, 6, false);
    canvas.drawPath(path, Paint()..shader = const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFF4A2A15), Color(0xFF26140A)]).createShader(r));
    canvas.drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..shader = goldGradient.createShader(r));
    final inner = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = .8
      ..color = K.gold.withValues(alpha: .5);
    canvas.drawRRect(RRect.fromRectAndRadius(r.deflate(5), const Radius.circular(8)), inner);
    for (final pt in [Offset(s.width / 2, 0), Offset(s.width / 2, s.height)]) {
      canvas.drawPath(starPath(pt, 5, 2.5, 4), Paint()..color = K.goldLight);
    }
    canvas.drawCircle(Offset(3, s.height / 2), 2.5, Paint()..color = K.gold);
    canvas.drawCircle(Offset(s.width - 3, s.height / 2), 2.5, Paint()..color = K.gold);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
