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

String? readPref(String k) {
  try {
    return web.window.localStorage.getItem(k);
  } catch (_) {
    return null;
  }
}

void writePref(String k, String v) {
  try {
    web.window.localStorage.setItem(k, v);
  } catch (_) {}
}

/// «Гнів Раміна»: гуркіт, удар гонга та шипіння окропу
void wrathSound() {
  tone(70, .7, type: 'sawtooth', vol: .09);
  tone(98, .6, type: 'square', vol: .05);
  Future.delayed(const Duration(milliseconds: 90), () => tone(55, .9, type: 'sawtooth', vol: .08));
  Future.delayed(const Duration(milliseconds: 160), () {
    tone(196, 1.1, type: 'triangle', vol: .07);
    tone(293, .9, type: 'sine', vol: .04);
  });
  for (var i = 0; i < 6; i++) {
    Future.delayed(Duration(milliseconds: 380 + i * 45), () => tone(1800 + i * 260.0, .05, type: 'sawtooth', vol: .012));
  }
}

void winTrickSound() {
  tone(523, .09, type: 'sine', vol: .04);
  Future.delayed(const Duration(milliseconds: 80), () => tone(784, .14, type: 'sine', vol: .04));
}

void chimeSound() {
  for (final (i, f) in [523.0, 659.0, 784.0, 1046.0].indexed) {
    Future.delayed(Duration(milliseconds: i * 110), () => tone(f, .35, type: 'sine', vol: .045));
  }
}
