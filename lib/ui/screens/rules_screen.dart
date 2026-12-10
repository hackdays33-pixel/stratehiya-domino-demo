import 'dart:convert';
import 'package:flutter/material.dart';
import '../../game/controller.dart';
import '../theme.dart';
import '../widgets.dart';

class RulesScreen extends StatelessWidget {
  final Settings settings;
  final VoidCallback onBack;
  const RulesScreen({super.key, required this.settings, required this.onBack});

  Widget _li(String t, {String? bold}) => Padding(
        padding: const EdgeInsets.only(bottom: 7),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Padding(padding: const EdgeInsets.only(top: 7, right: 9), child: Container(width: 5, height: 5, decoration: const BoxDecoration(color: K.gold, shape: BoxShape.circle))),
          Expanded(
            child: Text.rich(TextSpan(children: [
              if (bold != null) TextSpan(text: '$bold ', style: ui(14, w: FontWeight.w800, color: K.goldLight)),
              TextSpan(text: t),
            ]), style: ui(14, height: 1.45, w: FontWeight.w500)),
          ),
        ]),
      );

  @override
  Widget build(BuildContext context) {
    final cfg = const JsonEncoder.withIndent('  ').convert(settings.toConfig().toJson());
    return WoodBackground(
      child: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(14, 14, 14, 60),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 620),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                PageHeader('Правила демо', onBack: onBack),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: woodPanel(),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    Text('Базові правила (реалізовано)', style: display(19)),
                    const SizedBox(height: 10),
                    _li('Набір дубль-шість, 28 кісток, 4 гравці по 7 кісток.'),
                    _li('Перший раунд починає власник найстаршого дубля (6:6) і ходить ним. Далі першим ходить переможець попереднього раунду.'),
                    _li('Кістку ставлять до вільного кінця з тим самим числом. Якщо підходять обидва кінці, гравець сам обирає кінець.'),
                    _li('Немає ходу — автоматичний пропуск.'),
                    _li('«Доміно»: хто першим виклав усі кістки, отримує суму очок на руках суперників.'),
                    _li('«Риба» (гра заблокована): перемагає той, у кого найменше очок на руках. Порівну — нічия, очки не нараховуються.'),
                    _li('У режимі 2 на 2 партнер сидить навпроти, очки командні.'),
                    _li('Матч триває до цілі (61 / 101 / 151), після чого оголошується переможець.'),
                    const SizedBox(height: 10),
                    Wrap(crossAxisAlignment: WrapCrossAlignment.center, spacing: 8, runSpacing: 6, children: [
                      Text('Спецправила', style: display(19)),
                      const CfgTag('налаштовується під ваші правила'),
                    ]),
                    const SizedBox(height: 8),
                    Text('Нижче тимчасова логіка-заглушка. Точні правила замовника переносяться в конфігурацію рушія без переписування гри.',
                        style: ui(13, color: K.muted, height: 1.45)),
                    const SizedBox(height: 10),
                    _li("якщо дубль підходить, ходити треба ним; за пропуск ходу знімається 5 очок.", bold: "Обов'язковий:"),
                    _li('перероздача, якщо в когось 5+ дублів. Ризикована: без перероздачі, очки раунду ×2.', bold: 'Безпечна роздача:'),
                    _li('коли до цілі лишилося ≤ 7 очок, раунд треба закрити «доміно», бо «риба» не зараховується.', bold: '«Останні сім»:'),
                    _li('підказка ходу знімає 5 очок (механіка зниження очок).', bold: 'Рамін:'),
                    _li('бонуси за кістки, штрафи за зайві чи недостатні кістки, ставки — окремі пункти конфігурації.'),
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: const Color(0x66000000),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: K.gold.withValues(alpha: .2)),
                      ),
                      child: Text('// Конфігурація рушія правил (режим «${modeNames[settings.mode]}»)\n$cfg',
                          style: ui(11.5, color: const Color(0xFFE9D6A8), w: FontWeight.w500, height: 1.4)),
                    ),
                  ]),
                ),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}
