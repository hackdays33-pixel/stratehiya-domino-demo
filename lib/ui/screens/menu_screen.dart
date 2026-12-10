
import 'package:flutter/material.dart';
import '../../engine/rules.dart';
import '../../engine/ai.dart';
import '../../game/controller.dart';
import '../../util/test_targets.dart';
import '../painters.dart';
import '../theme.dart';
import '../widgets.dart';

const modeHints = {
  GameMode.standard: 'Класика: кожен сам за себе, очки за «доміно» та «рибу».',
  GameMode.mandatory: "Підходить дубль — ходиш ним; пропуск ходу знімає 5 очок. Правила налаштовуються під ваші.",
  GameMode.teams: 'Двоє на двоє: партнер сидить навпроти, очки командні.',
};

class MenuScreen extends StatefulWidget {
  final Settings settings;
  final int wallet;
  final VoidCallback onPlay, onLobby, onRules, onAdmin;
  const MenuScreen(
      {super.key, required this.settings, required this.wallet, required this.onPlay, required this.onLobby, required this.onRules, required this.onAdmin});
  @override
  State<MenuScreen> createState() => _MenuScreenState();
}

class _MenuScreenState extends State<MenuScreen> {
  Settings get s => widget.settings;
  @override
  Widget build(BuildContext context) {
    return WoodBackground(
      child: Stack(children: [
        Positioned.fill(
          child: SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 18, 16, 60),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 440),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    _brand(),
                    const SizedBox(height: 16),
                    _settingsCard(),
                    const SizedBox(height: 14),
                    TeaButton('Грати з ботами', key: TestTargets.key('btn:play'), primary: true, big: true, icon: Icons.play_arrow_rounded, onTap: widget.onPlay),
                    const SizedBox(height: 10),
                    Row(children: [
                      Expanded(child: TeaButton('Лобі / Онлайн', key: TestTargets.key('btn:lobby'), icon: Icons.groups_rounded, onTap: widget.onLobby)),
                      const SizedBox(width: 10),
                      Expanded(child: TeaButton('Правила', key: TestTargets.key('btn:rules'), icon: Icons.menu_book_rounded, onTap: widget.onRules)),
                    ]),
                    const SizedBox(height: 10),
                    TeaButton('Адмін-панель (демо)', key: TestTargets.key('btn:admin'), icon: Icons.admin_panel_settings_outlined, onTap: widget.onAdmin),
                    const SizedBox(height: 18),
                    Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
                      const Ramin(width: 82),
                      const SizedBox(width: 6),
                      const Flexible(
                        child: Padding(
                          padding: EdgeInsets.only(bottom: 44),
                          child: SpeechBubble('Салам! Я Рамін, ваш офіціант. Сідайте, чай уже несу.'),
                        ),
                      ),
                    ]),
                    const SizedBox(height: 8),
                    Text('Демо-концепт. У повній версії правила та очки рахує сервер, гра йде онлайн у реальному часі.',
                        textAlign: TextAlign.center, style: ui(12, color: K.muted)),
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
            Transform.translate(
                offset: const Offset(-18, 0),
                child: Transform.rotate(angle: -.26, child: const TileWidget(6, 6, u: 36))),
            Transform.translate(
                offset: const Offset(20, 4),
                child: Transform.rotate(angle: .22, child: const TileWidget(3, 5, u: 36))),
          ]),
        ),
        const SizedBox(height: 6),
        GoldText('Стратегія', display(54, w: FontWeight.w800, height: 1.05)),
        const SizedBox(height: 6),
        Text('ОНЛАЙН-ДОМІНО НА 4 ГРАВЦІВ', style: ui(12, color: K.muted, w: FontWeight.w800, ls: 2.2)),
        const SizedBox(height: 8),
        const OrnamentDivider(),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: const Color(0x55000000),
            borderRadius: BorderRadius.circular(99),
            border: Border.all(color: K.gold.withValues(alpha: .3)),
          ),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Container(width: 16, height: 16, decoration: BoxDecoration(shape: BoxShape.circle, gradient: goldGradient, border: Border.all(color: const Color(0xFF7A5014)))),
            const SizedBox(width: 7),
            Text('${widget.wallet}', style: ui(14, w: FontWeight.w800)),
            Text(' фішок', style: ui(13, color: K.muted)),
          ]),
        ),
      ]);

  Widget _settingsCard() => Container(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
        decoration: woodPanel(),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          const FieldLabel('Режим гри'),
          Seg<GameMode>(
            items: const [(GameMode.standard, 'Стандарт'), (GameMode.mandatory, "Обов'язковий"), (GameMode.teams, '2 на 2')],
            value: s.mode,
            onChanged: (v) => setState(() => s.mode = v),
          ),
          const SizedBox(height: 8),
          Text(modeHints[s.mode]!, style: ui(12.5, color: K.muted, height: 1.4)),
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              const FieldLabel('Гра до'),
              Seg<int>(small: true, items: const [(61, '61'), (101, '101'), (151, '151')], value: s.target, onChanged: (v) => setState(() => s.target = v)),
            ])),
            const SizedBox(width: 12),
            Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              const FieldLabel('Боти'),
              Seg<BotLevel>(
                  small: true,
                  items: const [(BotLevel.easy, 'Прості'), (BotLevel.smart, 'Розумні')],
                  value: s.level,
                  onChanged: (v) => setState(() => s.level = v)),
            ])),
          ]),
          Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
            Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              const FieldLabel('Роздача', tag: CfgTag()),
              Seg<DealType>(
                  small: true,
                  items: const [(DealType.safe, 'Безпечна'), (DealType.risky, 'Ризикована')],
                  value: s.deal,
                  onChanged: (v) => setState(() => s.deal = v)),
            ])),
            const SizedBox(width: 12),
            Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              const FieldLabel('Ставка'),
              Seg<int>(small: true, items: const [(0, '0'), (50, '50'), (200, '200')], value: s.bet, onChanged: (v) => setState(() => s.bet = v)),
            ])),
          ]),
          TeaToggle(
            value: s.lastSeven,
            onChanged: (v) => setState(() => s.lastSeven = v),
            label: Wrap(crossAxisAlignment: WrapCrossAlignment.center, spacing: 6, runSpacing: 4, children: [
              Text('Правило «останніх семи»', style: ui(14, w: FontWeight.w700)),
              const CfgTag(),
            ]),
          ),
        ]),
      );
}

