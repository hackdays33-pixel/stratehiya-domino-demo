import 'dart:async';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'game/controller.dart' show Settings;
import 'game/trick_controller.dart';
import 'i18n.dart';
import 'ui/screens/trick_screen.dart';
import 'ui/screens/lobby_screen.dart';
import 'ui/screens/menu_screen.dart';
import 'ui/screens/rules_screen.dart';
import 'ui/theme.dart';
import 'util/test_targets.dart';
import 'util/web_bridge.dart';

void _err(String e) {
  tstats.errors.add(e);
  consoleError(e);
  publishTStats();
}

void main() {
  runZonedGuarded(() {
    WidgetsFlutterBinding.ensureInitialized();
    FlutterError.onError = (d) {
      _err('FlutterError: ' + d.exceptionAsString());
      FlutterError.presentError(d);
    };
    PlatformDispatcher.instance.onError = (e, st) {
      _err('Uncaught: ' + e.toString());
      return true;
    };
    publishTStats();
    runApp(const StrategyApp());
  }, (e, st) => _err('Zone: ' + e.toString()));
}

enum Screen { menu, game, lobby, rules }

class StrategyApp extends StatefulWidget {
  const StrategyApp({super.key});
  @override
  State<StrategyApp> createState() => _StrategyAppState();
}

class _StrategyAppState extends State<StrategyApp> {
  final q = Uri.base.queryParameters;
  late final ctl = TrickController(auto: q['auto'] == '1', fast: q['auto'] == '1' || q['fast'] == '1');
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
    final l = q['lang'];
    if (l != null && langs.contains(l)) setLang(l);
    lang.addListener(() => setState(() {}));
    _loadFonts();
    _exportTimer = Timer.periodic(const Duration(milliseconds: 250), (_) => TestTargets.export());
  }

  Future<void> _loadFonts() async {
    try {
      GoogleFonts.playfairDisplay(fontWeight: FontWeight.w700);
      GoogleFonts.playfairDisplay(fontWeight: FontWeight.w800);
      GoogleFonts.manrope(fontWeight: FontWeight.w500);
      GoogleFonts.manrope(fontWeight: FontWeight.w600);
      GoogleFonts.manrope(fontWeight: FontWeight.w700);
      GoogleFonts.manrope(fontWeight: FontWeight.w800);
      GoogleFonts.manrope(fontWeight: FontWeight.w900);
      await GoogleFonts.pendingFonts().timeout(const Duration(seconds: 5));
    } catch (_) {}
    if (!mounted) return;
    setState(() => ready = true);
    final sc = q['screen'];
    if (sc == 'lobby') setState(() => screen = Screen.lobby);
    if (sc == 'rules') setState(() => screen = Screen.rules);
    if (ctl.auto) _play();
  }

  void _play({List<String>? names, bool demo = false, bool wrath = false}) {
    ctl.startMatch(botNames: names, demo: demo, wrathPreview: wrath);
    setState(() => screen = Screen.game);
  }

  void _menu() {
    ctl.leave();
    setState(() => screen = Screen.menu);
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Strategiya — sifarişli domino',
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
                        level: ctl.level,
                        onLevel: (v) => setState(() => ctl.level = v),
                        onPlay: () => _play(),
                        onDemo: () => _play(demo: true),
                        onWrath: () => _play(wrath: true),
                        onLobby: () => setState(() => screen = Screen.lobby),
                        onRules: () => setState(() => screen = Screen.rules),
                        onAdmin: () => goTo('admin.html'),
                      ),
                    Screen.game => TrickScreen(ctl: ctl, onMenu: _menu, onRules: () => setState(() => screen = Screen.rules)),
                    Screen.lobby => LobbyScreen(
                        settings: settings,
                        onBack: () => setState(() => screen = Screen.menu),
                        onStart: (s, names, room) => _play(names: names),
                      ),
                    Screen.rules => RulesScreen(onBack: () => setState(() => screen = ctl.game != null && ctl.game!.history.isNotEmpty ? Screen.menu : Screen.menu)),
                  },
                ),
              ),
      ),
    );
  }
}
