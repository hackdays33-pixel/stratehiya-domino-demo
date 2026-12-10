import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../engine/rules.dart';
import '../../game/controller.dart';
import '../../util/test_targets.dart';
import '../../util/web_bridge.dart';
import '../characters.dart';
import '../theme.dart';
import '../widgets.dart';

class Room {
  final String name, host;
  final GameMode mode;
  final int target, players, bet;
  final bool live, priv;
  const Room(this.name, this.host, this.mode, this.target, this.players, this.bet, {this.live = false, this.priv = false});
}

const rooms = [
  Room('Вечірня партія', 'Олег', GameMode.standard, 101, 3, 50),
  Room('Профі 2 на 2', 'Ірина', GameMode.teams, 151, 4, 200, live: true),
  Room("Обов'язковий для своїх", 'Сергій К.', GameMode.mandatory, 101, 2, 0, priv: true),
  Room('Новачки, заходьте', 'Аня', GameMode.standard, 61, 1, 0),
  Room('Чайхана «Рамін»', 'Ельдар', GameMode.teams, 101, 4, 50, live: true),
  Room("Турнір п'ятниці", 'Max_UA', GameMode.mandatory, 151, 3, 200),
];

class LobbyScreen extends StatefulWidget {
  final Settings settings;
  final VoidCallback onBack;
  final void Function(Settings s, List<String> names, String roomName) onStart;
  const LobbyScreen({super.key, required this.settings, required this.onBack, required this.onStart});
  @override
  State<LobbyScreen> createState() => _LobbyScreenState();
}

enum _View { list, create, wait, spectate }

class _Seat {
  final String name;
  final bool bot, you;
  _Seat(this.name, {this.bot = false, this.you = false});
}

class _LobbyScreenState extends State<LobbyScreen> {
  _View view = _View.list;
  GameMode? filter;
  Room? room;
  final seats = <_Seat>[];
  Timer? joinTimer;
  String link = '';
  bool copied = false;
  // форма створення
  final nameCtl = TextEditingController(text: 'Кімната Дмитра');
  GameMode cMode = GameMode.standard;
  int cTarget = 101;
  bool cPriv = true;

  @override
  void dispose() {
    joinTimer?.cancel();
    nameCtl.dispose();
    super.dispose();
  }

  void openWaiting(Room r) {
    joinTimer?.cancel();
    final code = List.generate(6, (_) => 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789'[Random().nextInt(32)]).join();
    final base = pageUrl().split('?').first.split('#').first;
    link = '$base?room=$code';
    seats
      ..clear()
      ..add(_Seat('Ви', you: true));
    const friends = ['Олег', 'Ірина', 'Сергій К.'];
    for (var k = 0; k < r.players && seats.length < 4; k++) {
      seats.add(_Seat(friends[k]));
    }
    if (seats.length < 3) {
      joinTimer = Timer(const Duration(milliseconds: 1800), () {
        if (!mounted || seats.length >= 4) return;
        setState(() => seats.add(_Seat(friends[seats.length - 1])));
      });
    }
    setState(() {
      room = r;
      copied = false;
      view = _View.wait;
    });
  }

  @override
  Widget build(BuildContext context) {
    return WoodBackground(
      child: Stack(children: [
        Positioned.fill(
          child: SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(14, 14, 14, 60),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 620),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    PageHeader('Лобі',
                        onBack: () => view == _View.list ? widget.onBack() : setState(() => view = _View.list),
                        trailing: Row(children: [
                          Container(width: 8, height: 8, decoration: BoxDecoration(color: K.ok, shape: BoxShape.circle, boxShadow: [BoxShadow(color: K.ok.withValues(alpha: .8), blurRadius: 8)])),
                          const SizedBox(width: 6),
                          Text('онлайн ', style: ui(12, color: K.muted)),
                          Text('1 284', style: ui(12, w: FontWeight.w800)),
                        ])),
                    const NoteBanner('Це макет лобі. У повній версії кімнати, запрошення й гра працюють онлайн у реальному часі через сервер на Elixir + Phoenix Channels.'),
                    const SizedBox(height: 12),
                    switch (view) {
                      _View.list => _list(),
                      _View.create => _create(),
                      _View.wait => _wait(),
                      _View.spectate => _spectate(),
                    },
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

  Widget _list() => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          Expanded(child: TeaButton('Створити кімнату', key: TestTargets.key('btn:create'), primary: true, icon: Icons.add, onTap: () => setState(() => view = _View.create))),
          const SizedBox(width: 10),
          Expanded(
              child: TeaButton('Швидка гра',
                  key: TestTargets.key('btn:quick'),
                  icon: Icons.bolt,
                  onTap: () => openWaiting(Room('Швидка гра', 'Ви', widget.settings.mode, widget.settings.target, 0, widget.settings.bet)))),
        ]),
        const SizedBox(height: 12),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(children: [
            for (final f in [null, GameMode.standard, GameMode.mandatory, GameMode.teams])
              Padding(
                padding: const EdgeInsets.only(right: 6),
                child: GestureDetector(
                  onTap: () => setState(() => filter = f),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 7),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(99),
                      color: filter == f ? const Color(0xFF6A1420) : const Color(0x33000000),
                      border: Border.all(color: K.gold.withValues(alpha: filter == f ? .7 : .25)),
                    ),
                    child: Text(f == null ? 'Усі' : modeNames[f]!, style: ui(12.5, w: FontWeight.w700, color: filter == f ? K.goldLight : K.muted)),
                  ),
                ),
              ),
          ]),
        ),
        const SizedBox(height: 12),
        for (var i = 0; i < rooms.length; i++)
          if (filter == null || rooms[i].mode == filter) _roomCard(i, rooms[i]),
      ]);

  Widget _roomCard(int i, Room r) {
    final full = r.players >= 4;
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: woodPanel(radius: 16),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                if (r.priv) const Padding(padding: EdgeInsets.only(right: 5), child: Icon(Icons.lock, size: 14, color: K.gold)),
                Flexible(child: Text(r.name, style: display(17, color: K.ink))),
              ]),
              const SizedBox(height: 2),
              Text('Створив: ${r.host}', style: ui(12, color: K.muted)),
            ]),
          ),
          r.live
              ? Text('● LIVE', style: ui(11, color: K.danger, w: FontWeight.w800))
              : Text('очікує', style: ui(11, color: K.gold, w: FontWeight.w800)),
        ]),
        const SizedBox(height: 9),
        Wrap(spacing: 6, runSpacing: 6, children: [Pill(modeNames[r.mode]!), Pill('до ${r.target}'), Pill('ставка ${r.bet}')]),
        const SizedBox(height: 10),
        Row(children: [
          for (var k = 0; k < 4; k++)
            Padding(
              padding: const EdgeInsets.only(right: 4),
              child: k < r.players
                  ? FaceAvatar(botFaces[(i + k) % 4], size: 26, ring: K.gold.withValues(alpha: .4))
                  : Container(
                      width: 26,
                      height: 26,
                      decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: K.muted.withValues(alpha: .5), width: 1.2)),
                    ),
            ),
          Text(' ${r.players}/4', style: ui(12, color: K.muted, w: FontWeight.w700)),
          const Spacer(),
          TeaButton(full ? 'Дивитися' : 'Приєднатися',
              key: TestTargets.key('btn:room$i'),
              small: true,
              primary: !full,
              icon: full ? Icons.visibility : null,
              onTap: () {
                if (full) {
                  setState(() {
                    room = r;
                    view = _View.spectate;
                  });
                } else {
                  openWaiting(r);
                }
              }),
        ]),
      ]),
    );
  }

  Widget _create() => Container(
        padding: const EdgeInsets.fromLTRB(16, 6, 16, 16),
        decoration: woodPanel(),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          const SizedBox(height: 8),
          Text('Нова кімната', style: display(20)),
          const FieldLabel('Назва'),
          TextField(
            controller: nameCtl,
            maxLength: 32,
            style: ui(14),
            cursorColor: K.gold,
            decoration: InputDecoration(
              counterText: '',
              isDense: true,
              filled: true,
              fillColor: const Color(0x55000000),
              enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: K.gold.withValues(alpha: .25))),
              focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: K.gold)),
            ),
          ),
          const FieldLabel('Режим'),
          Seg<GameMode>(
              items: const [(GameMode.standard, 'Стандарт'), (GameMode.mandatory, "Обов'язковий"), (GameMode.teams, '2 на 2')],
              value: cMode,
              onChanged: (v) => setState(() => cMode = v)),
          const FieldLabel('Гра до'),
          Seg<int>(small: true, items: const [(61, '61'), (101, '101'), (151, '151')], value: cTarget, onChanged: (v) => setState(() => cTarget = v)),
          TeaToggle(value: cPriv, onChanged: (v) => setState(() => cPriv = v), label: Text('Приватна (лише за запрошенням)', style: ui(14, w: FontWeight.w700))),
          const SizedBox(height: 16),
          Row(children: [
            Expanded(child: TeaButton('Скасувати', onTap: () => setState(() => view = _View.list))),
            const SizedBox(width: 10),
            Expanded(
                child: TeaButton('Створити',
                    key: TestTargets.key('btn:createRoom'),
                    primary: true,
                    onTap: () => openWaiting(Room(nameCtl.text.trim().isEmpty ? 'Моя кімната' : nameCtl.text.trim(), 'Ви', cMode, cTarget, 0, widget.settings.bet, priv: cPriv)))),
          ]),
        ]),
      );

  Widget _wait() {
    final r = room!;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: woodPanel(),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(r.name, style: display(21, color: K.ink)),
              const SizedBox(height: 8),
              Wrap(spacing: 6, runSpacing: 6, children: [
                Pill(modeNames[r.mode]!),
                Pill('до ${r.target}'),
                if (r.priv) const Pill('приватна', icon: Icons.lock),
              ]),
            ]),
          ),
          Text('очікуємо гравців', style: ui(11, color: K.gold, w: FontWeight.w800)),
        ]),
        const FieldLabel('Запросити друзів'),
        Row(children: [
          Expanded(
            child: Container(
              height: 40,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              alignment: Alignment.centerLeft,
              decoration: BoxDecoration(
                color: const Color(0x55000000),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: K.gold.withValues(alpha: .25)),
              ),
              child: Text(link, maxLines: 1, overflow: TextOverflow.ellipsis, style: ui(12, color: K.muted)),
            ),
          ),
          const SizedBox(width: 8),
          TeaButton(copied ? 'Скопійовано' : 'Копіювати',
              key: TestTargets.key('btn:copy'),
              small: true,
              primary: true,
              icon: copied ? Icons.check : Icons.copy,
              onTap: () async {
                try {
                  await Clipboard.setData(ClipboardData(text: link));
                } catch (_) {}
                if (!mounted) return;
                setState(() => copied = true);
                Timer(const Duration(milliseconds: 1600), () {
                  if (mounted) setState(() => copied = false);
                });
              }),
        ]),
        const SizedBox(height: 16),
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 10,
          crossAxisSpacing: 10,
          childAspectRatio: 1.45,
          children: [
            for (var i = 0; i < 4; i++)
              AnimatedContainer(
                duration: const Duration(milliseconds: 300),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(14),
                  color: i < seats.length ? const Color(0x22E8B95A) : const Color(0x22000000),
                  border: Border.all(color: i < seats.length ? K.gold.withValues(alpha: .55) : K.muted.withValues(alpha: .3)),
                ),
                child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                  i < seats.length
                      ? FaceAvatar(botFaces[i], size: 40)
                      : Container(
                          width: 40,
                          height: 40,
                          alignment: Alignment.center,
                          decoration: const BoxDecoration(shape: BoxShape.circle, color: Color(0x22FFFFFF)),
                          child: Text('?', style: ui(16, color: K.muted, w: FontWeight.w800))),
                  const SizedBox(height: 6),
                  Row(mainAxisSize: MainAxisSize.min, children: [
                    Text(i < seats.length ? seats[i].name : 'Очікуємо…', style: ui(13, w: FontWeight.w800)),
                    if (i < seats.length && seats[i].bot) const Padding(padding: EdgeInsets.only(left: 4), child: Icon(Icons.smart_toy_outlined, size: 14, color: K.gold)),
                  ]),
                  Text(r.mode == GameMode.teams ? (i.isEven ? 'Команда А' : 'Команда Б') : 'Місце ${i + 1}', style: ui(11, color: K.muted)),
                ]),
              ),
          ],
        ),
        const SizedBox(height: 10),
        Text('Порожні місця можна заповнити ботами. У повній версії друзі заходять за посиланням з будь-якого пристрою.',
            style: ui(12.5, color: K.muted, height: 1.4)),
        const SizedBox(height: 14),
        Row(children: [
          Expanded(
              child: TeaButton('Заповнити ботами',
                  key: TestTargets.key('btn:fill'),
                  icon: Icons.smart_toy_outlined,
                  onTap: () => setState(() {
                        const bn = ['Бот Андрій', 'Бот Марта', 'Бот Богдан'];
                        var j = 0;
                        while (seats.length < 4) {
                          seats.add(_Seat(bn[j++], bot: true));
                        }
                      }))),
          const SizedBox(width: 10),
          Expanded(
              child: TeaButton('Почати гру',
                  key: TestTargets.key('btn:startRoom'),
                  primary: true,
                  onTap: seats.length < 4
                      ? null
                      : () {
                          joinTimer?.cancel();
                          final s = widget.settings.copy()
                            ..mode = r.mode
                            ..target = r.target
                            ..bet = r.bet;
                          widget.onStart(s, [for (final x in seats.skip(1)) x.name], r.name);
                        })),
        ]),
        const SizedBox(height: 10),
        TeaButton('Вийти з кімнати', onTap: () {
          joinTimer?.cancel();
          setState(() => view = _View.list);
        }),
      ]),
    );
  }

  Widget _spectate() => Container(
        padding: const EdgeInsets.all(18),
        decoration: woodPanel(),
        child: Column(children: [
          Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            for (final sp in spectators) Padding(padding: const EdgeInsets.symmetric(horizontal: 4), child: FaceAvatar(sp.$2, size: 46)),
          ]),
          const SizedBox(height: 10),
          Text('Режим глядача', style: display(20)),
          const SizedBox(height: 8),
          Text('«${room?.name}»: гра вже йде. У повній версії тут трансляція столу в реальному часі, чат і реакції глядачів. Дозволи на перегляд видає господар кімнати.',
              textAlign: TextAlign.center, style: ui(13, color: K.muted, height: 1.45)),
          const SizedBox(height: 14),
          TeaButton('До списку кімнат', onTap: () => setState(() => view = _View.list)),
        ]),
      );
}
