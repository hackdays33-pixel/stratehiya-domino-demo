import 'package:flutter/material.dart';
import '../../i18n.dart';
import '../theme.dart';
import '../widgets.dart';

class RulesScreen extends StatelessWidget {
  final VoidCallback onBack;
  const RulesScreen({super.key, required this.onBack});

  Widget _block(String raw, {bool score = false}) {
    final parts = raw.split('|');
    final items = score ? parts[1].split(' · ') : [parts[1]];
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(parts[0], style: display(16.5, color: K.goldLight, w: FontWeight.w800)),
        const SizedBox(height: 5),
        for (final it in items)
          Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Padding(
                  padding: const EdgeInsets.only(top: 7, right: 9),
                  child: Container(width: 5, height: 5, decoration: const BoxDecoration(color: K.gold, shape: BoxShape.circle))),
              Expanded(child: Text(it, style: ui(14, height: 1.45, w: FontWeight.w500))),
            ]),
          ),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<String>(
        valueListenable: lang,
        builder: (_, __, ___) => WoodBackground(
          child: SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(14, 14, 14, 60),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 640),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    Row(children: [
                      Expanded(child: PageHeader(tr('rulesTitle'), onBack: onBack)),
                      const LangPill(),
                    ]),
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: woodPanel(),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                        for (final s in rulesList('sections')) _block(s),
                        const SizedBox(height: 4),
                        Text(tr('colDelta').toUpperCase() + ' · Puanlama', style: ui(12, color: K.muted, w: FontWeight.w800, ls: 1.2)),
                        const SizedBox(height: 8),
                        for (final s in rulesList('scoring')) _block(s, score: true),
                      ]),
                    ),
                  ]),
                ),
              ),
            ),
          ),
        ),
      );
}
