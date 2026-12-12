import 'package:flutter/material.dart';
import '../../engine/bid_ai.dart';
import '../../i18n.dart';
import '../../util/test_targets.dart';
import '../painters.dart';
import '../theme.dart';
import '../widgets.dart';

class MenuScreen extends StatefulWidget {
  final Bot level;
  final ValueChanged<Bot> onLevel;
  final VoidCallback onPlay, onDemo, onWrath, onLobby, onRules, onAdmin;
  const MenuScreen(
      {super.key,
      required this.level,
      required this.onLevel,
      required this.onPlay,
      required this.onDemo,
      required this.onWrath,
      required this.onLobby,
      required this.onRules,
      required this.onAdmin});
  @override
  State<MenuScreen> createState() => _MenuScreenState();
}

class _MenuScreenState extends State<MenuScreen> {
  @override
  Widget build(BuildContext context) {
    return WoodBackground(
      child: Stack(children: [
        Positioned.fill(
          child: SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 60),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 440),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    Align(alignment: Alignment.centerRight, child: LangPill(key: TestTargets.key('btn:lang'))),
                    _brand(),
                    const SizedBox(height: 14),
                    _settingsCard(),
                    const SizedBox(height: 14),
                    TeaButton(tr('play'), key: TestTargets.key('btn:play'), primary: true, big: true, icon: Icons.play_arrow_rounded, onTap: widget.onPlay),
                    const SizedBox(height: 10),
                    Row(children: [
                      Expanded(child: TeaButton(tr('lobby'), key: TestTargets.key('btn:lobby'), icon: Icons.groups_rounded, onTap: widget.onLobby)),
                      const SizedBox(width: 10),
                      Expanded(child: TeaButton(tr('rules'), key: TestTargets.key('btn:rules'), icon: Icons.menu_book_rounded, onTap: widget.onRules)),
                    ]),
                    const SizedBox(height: 14),
                    Container(
                      padding: const EdgeInsets.fromLTRB(12, 2, 12, 12),
                      decoration: woodPanel(),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                        FieldLabel(tr('demoTools')),
                        TeaButton(tr('demoJump'), key: TestTargets.key('btn:demo'), small: true, icon: Icons.fast_forward_rounded, onTap: widget.onDemo),
                        const SizedBox(height: 8),
                        TeaButton(tr('demoWrath'), key: TestTargets.key('btn:wrath'), small: true, icon: Icons.local_fire_department_rounded, onTap: widget.onWrath),
                        const SizedBox(height: 8),
                        TeaButton(tr('admin'), key: TestTargets.key('btn:admin'), small: true, icon: Icons.admin_panel_settings_outlined, onTap: widget.onAdmin),
                      ]),
                    ),
                    const SizedBox(height: 16),
                    Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
                      const Ramin(width: 82),
                      const SizedBox(width: 6),
                      Flexible(child: Padding(padding: const EdgeInsets.only(bottom: 44), child: SpeechBubble(tr('menuGreet')))),
                    ]),
                    const SizedBox(height: 8),
                    Text(tr('menuNote'), textAlign: TextAlign.center, style: ui(12, color: K.muted)),
                  ]),
                ),
              ),
            ),
          ),
        ),
        const Positioned(right: 12, bottom: 12, child: DemoBadge()),
      ]),
    );
  }

  Widget _brand() => Column(children: [
        SizedBox(
          height: 96,
          child: Stack(alignment: Alignment.center, children: [
            Container(
              width: 150,
              height: 90,
              decoration: BoxDecoration(shape: BoxShape.circle, boxShadow: [BoxShadow(color: K.gold.withValues(alpha: .22), blurRadius: 50)]),
            ),
            Transform.translate(offset: const Offset(-34, 0), child: Transform.rotate(angle: -.26, child: const TileWidget(6, 6, u: 34))),
            Transform.translate(offset: const Offset(4, 4), child: Transform.rotate(angle: .22, child: const TileWidget(5, 3, u: 34))),
            const Positioned(right: 70, bottom: 2, child: ArmuduGlass(size: 40)),
          ]),
        ),
        const SizedBox(height: 4),
        GoldText(tr('brand'), display(50, w: FontWeight.w800, height: 1.05)),
        const SizedBox(height: 6),
        Text(tr('subtitle'), textAlign: TextAlign.center, style: ui(12, color: K.muted, w: FontWeight.w800, ls: 2)),
        const SizedBox(height: 4),
        Text(tr('chayxana'), style: ui(10, color: K.gold, w: FontWeight.w800, ls: 2)),
        const SizedBox(height: 8),
        const OrnamentDivider(),
      ]);

  Widget _settingsCard() => Container(
        padding: const EdgeInsets.fromLTRB(16, 2, 16, 16),
        decoration: woodPanel(),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          FieldLabel(tr('language')),
          const LangSeg(),
          FieldLabel(tr('bots')),
          Seg<Bot>(
            items: [(Bot.easy, tr('easy')), (Bot.smart, tr('smart'))],
            value: widget.level,
            onChanged: (v) => setState(() => widget.onLevel(v)),
          ),
          const SizedBox(height: 10),
          Text(tr('menuRules'), style: ui(12.5, color: K.muted, height: 1.4)),
        ]),
      );
}
