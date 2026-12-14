import 'dart:async';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'engine/bid_ai.dart';
import 'engine/bidding.dart';
import 'game/trick_controller.dart';
import 'i18n.dart';
import 'ui/screens/trick_screen.dart';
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
    runApp(const StrategyApp());
  }, (e, st) => _err('Zone: ' + e.toString()));
}

enum Screen { menu, game, rules }

class StrategyApp extends StatefulWidget {
  const StrategyApp({super.key});
  @override
  State<StrategyApp> createState() => _StrategyAppState();
}

class _StrategyAppState extends State<StrategyApp> {
  final q = Uri.base.queryParameters;
  // QA hooks (automated screenshots / soak tests) exist only with ?qa=1 and are invisible
  late final bool qa = q['qa'] == '1';
  late final ctl = TrickController(auto: qa && q['auto'] == '1', fast: qa && (q['auto'] == '1' || q['fast'] == '1'));
  Screen screen = Screen.menu;
  Screen _rulesBack = Screen.menu;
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
    qaMode = qa;
    if (qa) ctl.rig = q['rig'];
    if (ctl.auto) soundOn = false;
    final l = q['lang'];
    if (l != null && langs.contains(l)) setLang(l);
    final t = int.tryParse(readPref('str_target') ?? '');
    if (t != null && t >= targetMin && t <= targetMax && t % targetStep == 0) ctl.target = t;
    ctl.mecbur = readPref('str_mecbur') == '1';
    ctl.level = readPref('str_level') == 'easy' ? Bot.easy : Bot.smart;
    lang.addListener(() => setState(() {}));
    _loadFonts();
    if (qa) {
      publishTStats();
      _exportTimer = Timer.periodic(const Duration(milliseconds: 250), (_) => TestTargets.export());
    }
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
    if (q['screen'] == 'rules') setState(() => screen = Screen.rules);
    if (ctl.auto) _play();
  }

  void _play() {
    ctl.startMatch();
    setState(() => screen = Screen.game);
  }

  void _menu() {
    ctl.leave();
    setState(() => screen = Screen.menu);
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Strateji',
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
                        target: ctl.target,
                        mecbur: ctl.mecbur,
                        onLevel: (v) => setState(() {
                          ctl.level = v;
                          writePref('str_level', v.name);
                        }),
                        onTarget: (v) => setState(() {
                          ctl.target = v.clamp(targetMin, targetMax);
                          writePref('str_target', ctl.target.toString());
                        }),
                        onMecbur: (v) => setState(() {
                          ctl.mecbur = v;
                          writePref('str_mecbur', v ? '1' : '0');
                        }),
                        onPlay: _play,
                        onRules: () => setState(() {
                          _rulesBack = Screen.menu;
                          screen = Screen.rules;
                        }),
                      ),
                    Screen.game => TrickScreen(
                        ctl: ctl,
                        onMenu: _menu,
                        onRules: () => setState(() {
                          _rulesBack = Screen.game;
                          screen = Screen.rules;
                        })),
                    Screen.rules => RulesScreen(onBack: () => setState(() => screen = ctl.game != null && _rulesBack == Screen.game ? Screen.game : Screen.menu)),
                  },
                ),
              ),
      ),
    );
  }
}
