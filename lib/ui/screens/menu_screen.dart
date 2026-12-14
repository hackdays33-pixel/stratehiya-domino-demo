import 'package:flutter/material.dart';
import '../../engine/bid_ai.dart';
import '../../engine/bidding.dart';
import '../../i18n.dart';
import '../../util/test_targets.dart';
import '../painters.dart';
import '../theme.dart';
import '../widgets.dart';

class MenuScreen extends StatefulWidget {
  final Bot level;
  final int target;
  final bool mecbur;
  final ValueChanged<Bot> onLevel;
  final ValueChanged<int> onTarget;
  final ValueChanged<bool> onMecbur;
  final VoidCallback onPlay, onRules;
  const MenuScreen(
      {super.key,
      required this.level,
      required this.target,
      required this.mecbur,
      required this.onLevel,
      required this.onTarget,
      required this.onMecbur,
      required this.onPlay,
      required this.onRules});
  @override
  State<MenuScreen> createState() => _MenuScreenState();
}

class _MenuScreenState extends State<MenuScreen> {
  @override
  Widget build(BuildContext context) {
    return WoodBackground(
      child: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 40),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Align(alignment: Alignment.centerRight, child: LangPill(key: TestTargets.key('btn:lang'))),
                _brand(),
                const SizedBox(height: 12),
                _settingsCard(),
                const SizedBox(height: 14),
                TeaButton(tr('play'), key: TestTargets.key('btn:play'), primary: true, big: true, icon: Icons.play_arrow_rounded, onTap: widget.onPlay),
                const SizedBox(height: 10),
                TeaButton(tr('rules'), key: TestTargets.key('btn:rules'), icon: Icons.menu_book_rounded, onTap: widget.onRules),
                const SizedBox(height: 14),
                Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
                  const Ramin(width: 78),
                  const SizedBox(width: 6),
                  Flexible(child: Padding(padding: const EdgeInsets.only(bottom: 40), child: SpeechBubble(tr('menuGreet')))),
                ]),
              ]),
            ),
          ),
        ),
      ),
    );
  }

  Widget _brand() => Column(children: [
        SizedBox(
          height: 84,
          child: Stack(alignment: Alignment.center, children: [
            Container(
              width: 150,
              height: 80,
              decoration: BoxDecoration(shape: BoxShape.circle, boxShadow: [BoxShadow(color: K.gold.withValues(alpha: .22), blurRadius: 50)]),
            ),
            Transform.translate(offset: const Offset(-34, 0), child: Transform.rotate(angle: -.26, child: const TileWidget(6, 6, u: 30))),
            Transform.translate(offset: const Offset(4, 4), child: Transform.rotate(angle: .22, child: const TileWidget(1, 0, u: 30))),
            const Positioned(right: 72, bottom: 2, child: ArmuduGlass(size: 36)),
          ]),
        ),
        const SizedBox(height: 2),
        GoldText(tr('brand'), display(48, w: FontWeight.w800, height: 1.05)),
        const SizedBox(height: 4),
        Text(tr('subtitle'), textAlign: TextAlign.center, style: ui(12, color: K.muted, w: FontWeight.w800, ls: 2)),
        const SizedBox(height: 3),
        Text(tr('chayxana'), style: ui(10, color: K.gold, w: FontWeight.w800, ls: 2)),
        const SizedBox(height: 6),
        const OrnamentDivider(),
      ]);

  Widget _stepBtn(IconData icon, String key, bool enabled, VoidCallback onTap) => GestureDetector(
        key: TestTargets.key(key),
        onTap: enabled ? onTap : null,
        child: Opacity(
          opacity: enabled ? 1 : .35,
          child: Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: const RadialGradient(colors: [Color(0xFF3E2413), Color(0xFF1E1007)]),
              border: Border.all(color: K.gold, width: 1.4),
            ),
            child: Icon(icon, color: K.gold, size: 22),
          ),
        ),
      );

  Widget _settingsCard() {
    final t = widget.target;
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      decoration: woodPanel(),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        FieldLabel(tr('mode')),
        Seg<bool>(
          key: TestTargets.key('seg:mode'),
          items: [(false, tr('modeNormal')), (true, tr('modeMecbur'))],
          value: widget.mecbur,
          onChanged: (v) => setState(() => widget.onMecbur(v)),
        ),
        const SizedBox(height: 6),
        Text(tr(widget.mecbur ? 'mecburNote' : 'normalNote'), style: ui(12, color: K.muted, height: 1.35)),
        FieldLabel(tr('target')),
        Row(children: [
          _stepBtn(Icons.remove_rounded, 'btn:target-', t > targetMin, () => setState(() => widget.onTarget(t - targetStep))),
          Expanded(
            child: Column(children: [
              GoldText(t.toString(), display(34, w: FontWeight.w800, height: 1)),
              const SizedBox(height: 2),
              Text(tr('targetNote'), textAlign: TextAlign.center, style: ui(10.5, color: K.muted)),
            ]),
          ),
          _stepBtn(Icons.add_rounded, 'btn:target+', t < targetMax, () => setState(() => widget.onTarget(t + targetStep))),
        ]),
        FieldLabel(tr('bots')),
        Seg<Bot>(
          items: [(Bot.easy, tr('easy')), (Bot.smart, tr('smart'))],
          value: widget.level,
          onChanged: (v) => setState(() => widget.onLevel(v)),
        ),
        const SizedBox(height: 10),
        Text(tr('menuRules'), style: ui(12, color: K.muted, height: 1.4)),
      ]),
    );
  }
}
