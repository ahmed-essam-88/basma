import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'ui.dart';

const _accent = Color(0xFFF472B6);

void main() => runApp(const BasmaApp());

class BasmaApp extends StatelessWidget {
  const BasmaApp({super.key});
  @override
  Widget build(BuildContext context) =>
      MaterialApp(debugShowCheckedModeBanner: false, theme: appTheme(_accent), home: const Home());
}

class Day {
  Day(this.date, this.mood, this.note);
  String date;
  int mood;
  String note;
  Map<String, dynamic> toJson() => {'d': date, 'm': mood, 'n': note};
  static Day from(Map<String, dynamic> j) => Day(j['d'] as String, j['m'] as int, j['n'] as String);
}

const _faces = ['😞', '🙁', '😐', '🙂', '😄'];
const _enMood = ['Rough', 'Low', 'Okay', 'Good', 'Great'];
const _arMood = ['صعب', 'واطي', 'عادي', 'كويس', 'جميل'];

class Home extends StatefulWidget {
  const Home({super.key});
  @override
  State<Home> createState() => _HomeState();
}

class _HomeState extends State<Home> {
  bool ar = false;
  List<Day> days = [];
  int mood = 3;
  final note = TextEditingController();
  S get s => S(ar);

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final p = await SharedPreferences.getInstance();
    final raw = p.getString('basma.days');
    setState(() {
      ar = p.getBool('basma.ar') ?? false;
      days = raw == null
          ? <Day>[]
          : (jsonDecode(raw) as List).map((e) => Day.from(e as Map<String, dynamic>)).toList();
      final today = days.where((d) => d.date == iso(DateTime.now()));
      if (today.isNotEmpty) {
        mood = today.first.mood;
        note.text = today.first.note;
      }
    });
  }

  Future<void> _save() async {
    final p = await SharedPreferences.getInstance();
    await p.setString('basma.days', jsonEncode(days.map((d) => d.toJson()).toList()));
  }

  void _write() {
    final today = iso(DateTime.now());
    setState(() {
      days.removeWhere((d) => d.date == today);
      days.add(Day(today, mood, note.text.trim()));
      days.sort((a, b) => a.date.compareTo(b.date));
    });
    _save();
  }

  int get streak {
    var n = 0;
    var cursor = DateTime.now();
    final set = days.map((d) => d.date).toSet();
    if (!set.contains(iso(cursor))) cursor = cursor.subtract(const Duration(days: 1));
    while (set.contains(iso(cursor))) {
      n++;
      cursor = cursor.subtract(const Duration(days: 1));
    }
    return n;
  }

  @override
  Widget build(BuildContext context) {
    final avg = days.isEmpty ? 0.0 : days.fold<int>(0, (p, d) => p + d.mood) / days.length;
    final strip = List.generate(30, (i) {
      final d = DateTime.now().subtract(Duration(days: 29 - i));
      final found = days.where((x) => x.date == iso(d));
      return MapEntry(d, found.isEmpty ? 0 : found.first.mood);
    });

    return Screen(
      title: 'BASMA',
      accent: _accent,
      ar: ar,
      onLang: () {
        setState(() => ar = !ar);
        SharedPreferences.getInstance().then((p) => p.setBool('basma.ar', ar));
      },
      child: ListView(
        padding: const EdgeInsets.fromLTRB(18, 8, 18, 24),
        children: [
          Text(s.t('How was today, really?', 'النهاردة كان عامل إيه، بجد؟'),
              style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w900, height: 1.15)),
          const SizedBox(height: 6),
          Text(
              s.t('One tap for the mood and a line about the day. Thirty days later you can see the shape of the month.',
                  'ضغطة واحدة للمزاج وسطر عن اليوم. بعد تلاتين يوم تشوف شكل الشهر.'),
              style: const TextStyle(color: Color(0xFF9AA3B8), height: 1.5)),
          const SizedBox(height: 16),
          Row(children: [
            Expanded(child: _stat(s.t('Streak', 'سلسلة'), '$streak')),
            const SizedBox(width: 10),
            Expanded(child: _stat(s.t('Average', 'المتوسط'), days.isEmpty ? '—' : avg.toStringAsFixed(1))),
            const SizedBox(width: 10),
            Expanded(child: _stat(s.t('Days logged', 'أيام متسجلة'), '${days.length}')),
          ]),
          const SizedBox(height: 16),
          Panel(
            accent: _accent,
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Label(s.t('Today', 'النهاردة'), accent: _accent),
              const SizedBox(height: 14),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: List.generate(5, (i) {
                  final on = mood == i + 1;
                  return GestureDetector(
                    onTap: () => setState(() => mood = i + 1),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                      decoration: BoxDecoration(
                        color: on ? _accent.withOpacity(0.18) : Colors.white.withOpacity(0.04),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: on ? _accent : Colors.white.withOpacity(0.10)),
                      ),
                      child: Column(children: [
                        Text(_faces[i], style: const TextStyle(fontSize: 24)),
                        const SizedBox(height: 6),
                        Text(ar ? _arMood[i] : _enMood[i],
                            style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                                color: on ? _accent : const Color(0xFF8C96AE))),
                      ]),
                    ),
                  );
                }),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: note,
                maxLines: 3,
                decoration: InputDecoration(
                    labelText: s.t('One line about today', 'سطر عن النهاردة'),
                    hintText: s.t('What made it that way', 'إيه اللي خلاها كده')),
              ),
              const SizedBox(height: 12),
              Solid(label: s.t('Save today', 'حفظ النهاردة'), accent: _accent, icon: Icons.check, onTap: _write),
            ]),
          ),
          const SizedBox(height: 20),
          Label(s.t('Last 30 days', 'آخر ٣٠ يوم')),
          const SizedBox(height: 10),
          Panel(
            pad: const EdgeInsets.all(14),
            child: Wrap(
              spacing: 5,
              runSpacing: 5,
              children: strip.map((e) {
                final c = e.value == 0
                    ? Colors.white.withOpacity(0.06)
                    : Color.lerp(const Color(0xFFF87171), _accent, (e.value - 1) / 4)!;
                return Tooltip(
                  message: '${e.key.day}/${e.key.month}',
                  child: Container(
                    width: 20,
                    height: 20,
                    decoration: BoxDecoration(color: c, borderRadius: BorderRadius.circular(6)),
                  ),
                );
              }).toList(),
            ),
          ),
          if (days.isNotEmpty) ...[
            const SizedBox(height: 20),
            Label(s.t('Recent entries', 'آخر التسجيلات')),
            const SizedBox(height: 10),
            ...days.reversed.take(10).map((d) => Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Panel(
                    pad: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    child: Row(children: [
                      Text(_faces[d.mood - 1], style: const TextStyle(fontSize: 20)),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(d.date, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                          if (d.note.isNotEmpty)
                            Text(d.note,
                                style: const TextStyle(fontSize: 12, color: Color(0xFF9AA3B8))),
                        ]),
                      ),
                      IconButton(
                        icon: const Icon(Icons.delete_outline, size: 18, color: Color(0xFF6E778C)),
                        onPressed: () {
                          setState(() => days.remove(d));
                          _save();
                        },
                      ),
                    ]),
                  ),
                )),
          ],
        ],
      ),
    );
  }

  Widget _stat(String label, String value) => Panel(
        pad: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(label, maxLines: 1, style: const TextStyle(fontSize: 11, color: Color(0xFF8C96AE))),
          const SizedBox(height: 8),
          Text(value, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900)),
        ]),
      );
}
