import 'package:flutter/widgets.dart';
import 'web_bridge.dart';

/// Реєстр віджетів, координати яких експортуються для автотестів у window.__dominoTargets
class TestTargets {
  static final Map<String, GlobalKey> _keys = {};
  static GlobalKey key(String name) => _keys.putIfAbsent(name, () => GlobalKey(debugLabel: name));
  static void forget(String prefix) => _keys.removeWhere((k, v) => k.startsWith(prefix));

  static Map<String, Object> centers() {
    final out = <String, Object>{};
    _keys.forEach((name, k) {
      final ctx = k.currentContext;
      final ro = ctx?.findRenderObject();
      if (ro is RenderBox && ro.attached && ro.hasSize) {
        final c = ro.localToGlobal(ro.size.center(Offset.zero));
        out[name] = {'x': c.dx, 'y': c.dy};
      }
    });
    return out;
  }

  static Map<String, Object> Function()? extra;
  static void export() {
    final c = centers();
    try {
      if (extra != null) c.addAll(extra!());
    } catch (_) {}
    publish('__dominoTargets', c);
  }
}
