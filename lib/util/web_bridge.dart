// Місток до браузера: звук (WebAudio), тест-хуки для автотестів, переходи.
import 'dart:convert';
import 'dart:js_interop';
import 'dart:js_interop_unsafe';
import 'package:web/web.dart' as web;

void publish(String key, Object value) {
  try {
    (web.window as JSObject).setProperty(key.toJS, jsonEncode(value).toJS);
  } catch (_) {}
}

void consoleError(String msg) {
  try {
    web.console.error(msg.toJS);
  } catch (_) {}
}

web.AudioContext? _ctx;
bool soundOn = true;
void tone(double freq, double dur, {String type = 'triangle', double vol = .06}) {
  if (!soundOn) return;
  try {
    _ctx ??= web.AudioContext();
    final ctx = _ctx!;
    final o = ctx.createOscillator();
    final g = ctx.createGain();
    o.type = type;
    o.frequency.value = freq;
    g.gain.setValueAtTime(vol, ctx.currentTime);
    g.gain.exponentialRampToValueAtTime(.0001, ctx.currentTime + dur);
    o.connect(g);
    g.connect(ctx.destination);
    o.start();
    o.stop(ctx.currentTime + dur);
  } catch (_) {}
}

void clickSound() => tone(620, .06, type: 'sine', vol: .035);
void clackSound() {
  tone(190, .08, type: 'square', vol: .04);
  Future.delayed(const Duration(milliseconds: 25), () => tone(340, .05, vol: .035));
}

void goTo(String url) {
  web.window.location.href = url;
}

String pageUrl() => web.window.location.href;

int readWallet() {
  try {
    final v = web.window.localStorage.getItem('str_wallet');
    return int.tryParse(v ?? '') ?? 1000;
  } catch (_) {
    return 1000;
  }
}

void writeWallet(int v) {
  try {
    web.window.localStorage.setItem('str_wallet', '$v');
  } catch (_) {}
}
