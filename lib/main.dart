import 'dart:async';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'engine/ai.dart';
import 'engine/rules.dart';
import 'game/controller.dart';
import 'ui/screens/game_screen.dart';
import 'ui/screens/lobby_screen.dart';
import 'ui/screens/menu_screen.dart';
import 'ui/screens/rules_screen.dart';
import 'ui/theme.dart';
import 'util/test_targets.dart';
import 'util/web_bridge.dart';

void _err(String e) {
  stats.errors.add(e);
  consoleError(e);
  publishStats();
}

void main() {
  runZonedGuarded(() {
    WidgetsFlutterBinding.ensureInitialized();
    FlutterError.onError = (d) {
      _err('FlutterError: ${d.exceptionAsString()}');
      FlutterError.presentError(d);
    };
    PlatformDispatcher.instance.onError = (e, st) {
      _err('Uncaught: $e');
      return true;
    };
    publishStats();
    runApp(const StrategyApp());
  }, (e, st) => _err('Zone: $e'));
}

enum Screen { menu, game, lobby, rules }

class StrategyApp extends StatefulWidget {
  const StrategyApp({super.key});
  @override
  State<StrategyApp> createState() => _StrategyAppState();
}

class _StrategyAppState extends State<StrategyApp> {
  final q = Uri.base.queryParameters;
  late final ctl = GameController(auto: q['auto'] == '1', fast: q['auto'] == '1' || q['fast'] == '1');
  final settings = Settings();
  Screen screen = Screen.menu;
  bool ready = false;
  Timer? _exportTimer;

  @override
  void dispose() {
    _exportTimer?.cancel();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    if (ctl.auto) soundOn = false;
    _loadFonts();
    _exportTimer = Timer.periodic(const Duration(milliseconds: 250), (_) => TestTargets.export());
  }

  Future<void> _loadFonts() async {
    try {
      GoogleFonts.playfairDisplay(fontWeight: FontWeight.w700);
      GoogleFonts.playfairDisplay(fontWeight: FontWeight.w800);
      GoogleFonts.manrope(fontWeight: FontWeight.w600);
      GoogleFonts.manrope(fontWeight: FontWeight.w700);
      GoogleFonts.manrope(fontWeight: FontWeight.w800);
      GoogleFonts.manrope(fontWeight: FontWeight.w500);
      await GoogleFonts.pendingFonts().timeout(const Duration(seconds: 5));
    } catch (_) {}
    if (!mounted) return;
    setState(() => ready = true);
    final sc = q['screen'];
    if (sc == 'lobby') setState(() => screen = Screen.lobby);
    if (sc == 'rules') setState(() => screen = Screen.rules);
    settings.mode = GameMode.values.firstWhere((m) => m.name == q['mode'], orElse: () => GameMode.standard);
    if (ctl.auto) {
      settings.mode = GameMode.values.firstWhere((m) => m.name == q['mode'], orElse: () => GameMode.standard);
      settings.level = BotLevel.values.firstWhere((m) => m.name == q['level'], orElse: () => BotLevel.smart);
      settings.deal = DealType.values.firstWhere((m) => m.name == q['deal'], orElse: () => DealType.safe);
      settings.target = int.tryParse(q['target'] ?? '') ?? 101;
      _play(settings, null);
    }
  }

  void _play(Settings s, List<String>? names, {String? room}) {
    ctl.startMatch(s, botNames: names);
    if (room != null) ctl.say('Кімнату «$room» відкрито. Демо: суперники тут — боти.');
    setState(() => screen = Screen.game);
  }

  void _menu() {
    ctl.leave();
    setState(() => screen = Screen.menu);
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: '«Стратегія» — онлайн-доміно',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(brightness: Brightness.dark, scaffoldBackgroundColor: K.wood0, colorScheme: const ColorScheme.dark(primary: K.gold)),
      home: Scaffold(
        body: !ready
            ? const ColoredBox(color: K.wood0, child: Center(child: CircularProgressIndicator(color: K.gold, strokeWidth: 2)))
            : AnimatedSwitcher(
                duration: const Duration(milliseconds: 280),
                child: KeyedSubtree(
                  key: ValueKey(screen),
                  child: switch (screen) {
                    Screen.menu => MenuScreen(
                        settings: settings,
                        wallet: ctl.wallet,
                        onPlay: () => _play(settings, null),
                        onLobby: () => setState(() => screen = Screen.lobby),
                        onRules: () => setState(() => screen = Screen.rules),
                        onAdmin: () => goTo('admin.html'),
                      ),
                    Screen.game => GameScreen(ctl: ctl, onMenu: _menu),
                    Screen.lobby => LobbyScreen(
                        settings: settings,
                        onBack: () => setState(() => screen = Screen.menu),
                        onStart: (s, names, room) => _play(s, names, room: room),
                      ),
                    Screen.rules => RulesScreen(settings: settings, onBack: () => setState(() => screen = Screen.menu)),
                  },
                ),
              ),
      ),
    );
  }
}
