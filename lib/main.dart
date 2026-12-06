import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

void main() => runApp(const GreenhouseApp());

class GreenhouseApp extends StatelessWidget {
  const GreenhouseApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Р РѕР·СѓРјРЅР° С‚РµРїР»РёС†СЏ',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF247D59)),
        scaffoldBackgroundColor: const Color(0xFFF1F6F2),
        useMaterial3: true,
      ),
      home: const GreenhouseDashboard(),
    );
  }
}

class SensorSnapshot {
  const SensorSnapshot(this.temperature, this.humidity, this.light, this.time);
  final double temperature;
  final double humidity;
  final double light;
  final DateTime time;
}

enum DemoMode { normal, empty, error }

class GreenhouseDashboard extends StatefulWidget {
  const GreenhouseDashboard({super.key});

  @override
  State<GreenhouseDashboard> createState() => _GreenhouseDashboardState();
}

class _GreenhouseDashboardState extends State<GreenhouseDashboard> {
  final _random = math.Random();
  final _controller = StreamController<SensorSnapshot>.broadcast();
  final _history = <SensorSnapshot>[];
  Timer? _timer;
  Future<SensorSnapshot?>? _initialLoad;
  SensorSnapshot? _current;
  DemoMode _mode = DemoMode.normal;
  bool _paused = false;

  @override
  void initState() {
    super.initState();
    _reload();
  }

  Future<double> _fetchSensor(double value) async {
    await Future<void>.delayed(
      Duration(milliseconds: 350 + _random.nextInt(750)),
    );
    if (_mode == DemoMode.error) {
      throw StateError('Р”РµРјРѕРЅСЃС‚СЂР°С†С–Р№РЅР° РїРѕРјРёР»РєР° РѕС‚СЂРёРјР°РЅРЅСЏ РґР°РЅРёС…');
    }
    return value;
  }

  Future<SensorSnapshot?> _loadData() async {
    if (_mode == DemoMode.empty) {
      await Future<void>.delayed(const Duration(milliseconds: 850));
      return null;
    }
    final results = await Future.wait<double>([
      _fetchSensor(22 + _random.nextDouble() * 9),
      _fetchSensor(48 + _random.nextDouble() * 34),
      _fetchSensor(380 + _random.nextDouble() * 550),
    ]).timeout(const Duration(seconds: 4));
    return SensorSnapshot(results[0], results[1], results[2], DateTime.now());
  }

  void _reload() {
    _timer?.cancel();
    _history.clear();
    _current = null;
    _paused = false;
    setState(() {
      _initialLoad = _loadData();
    });
  }

  void _startUpdates(SensorSnapshot initial) {
    _timer?.cancel();
    _current = initial;
    _history.add(initial);
    _timer = Timer.periodic(const Duration(milliseconds: 1500), (_) {
      if (_paused || _current == null) return;
      final previous = _current!;
      final next = SensorSnapshot(
        (previous.temperature + (_random.nextDouble() - .5) * 2.2).clamp(14.0, 42.0).toDouble(),
        (previous.humidity + (_random.nextDouble() - .5) * 6).clamp(25.0, 95.0).toDouble(),
        (previous.light + (_random.nextDouble() - .5) * 100).clamp(100.0, 1200.0).toDouble(),
        DateTime.now(),
      );
      _current = next;
      _history.add(next);
      if (_history.length > 18) _history.removeAt(0);
      _controller.add(next);
      setState(() {});
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _controller.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: const Color(0xFF176143),
        foregroundColor: Colors.white,
        title: const Text('Р РѕР·СѓРјРЅР° С‚РµРїР»РёС†СЏ'),
        actions: [
          IconButton(
            tooltip: 'РџРѕРІС‚РѕСЂРЅРµ Р·Р°РІР°РЅС‚Р°Р¶РµРЅРЅСЏ',
            icon: const Icon(Icons.refresh),
            onPressed: _reload,
          ),
        ],
      ),
      body: FutureBuilder<SensorSnapshot?>(
        future: _initialLoad,
        builder: (context, initial) {
          if (initial.connectionState != ConnectionState.done) {
            return const Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  CircularProgressIndicator(),
                  SizedBox(height: 16),
                  Text('Р—Р°РІР°РЅС‚Р°Р¶СѓС”РјРѕ РїРѕРєР°Р·РЅРёРєРё С‚РµРїР»РёС†С–вЂ¦'),
                ],
              ),
            );
          }
          if (initial.hasError) {
            return _statePanel(
              Icons.wifi_off,
              'РџРѕРјРёР»РєР° Р·Р°РІР°РЅС‚Р°Р¶РµРЅРЅСЏ',
              '${initial.error}',
            );
          }
          if (!initial.hasData) {
            return _statePanel(
              Icons.inbox_outlined,
              'Р”Р°РЅС– РІС–РґСЃСѓС‚РЅС–',
              'РЎРїСЂРѕР±СѓР№С‚Рµ РѕРЅРѕРІРёС‚Рё РїРѕРєР°Р·РЅРёРєРё.',
            );
          }
          if (_current == null) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (mounted && _current == null) {
                _startUpdates(initial.data!);
                setState(() {});
              }
            });
          }
          return StreamBuilder<SensorSnapshot>(
            stream: _controller.stream,
            initialData: initial.data,
            builder: (context, latest) {
              final reading = latest.data ?? initial.data!;
              final alert = reading.temperature > 30 ||
                  reading.humidity < 40 ||
                  reading.light > 900;
              return ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  _topStatus(alert),
                  const SizedBox(height: 14),
                  Container(
                    height: 252,
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFFB9E2DB), Color(0xFFE7F4D3)],
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                      ),
                      borderRadius: BorderRadius.circular(24),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: CustomPaint(
                      painter: GreenhousePainter(alert: alert),
                      child: const SizedBox.expand(),
                    ),
                  ),
                  const SizedBox(height: 16),
                  LayoutBuilder(builder: (context, constraints) {
                    final narrow = constraints.maxWidth < 620;
                    final cards = [
                      _sensorCard(
                        'РўРµРјРїРµСЂР°С‚СѓСЂР°',
                        '${reading.temperature.toStringAsFixed(1)} В°C',
                        'РќРѕСЂРјР°: РґРѕ 30 В°C',
                        Icons.thermostat,
                        reading.temperature > 30,
                        _history.map((v) => v.temperature).toList(),
                      ),
                      _sensorCard(
                        'Р’РѕР»РѕРіС–СЃС‚СЊ',
                        '${reading.humidity.toStringAsFixed(0)} %',
                        'РќРѕСЂРјР°: РІС–Рґ 40 %',
                        Icons.water_drop_outlined,
                        reading.humidity < 40,
                        _history.map((v) => v.humidity).toList(),
                      ),
                      _sensorCard(
                        'РћСЃРІС–С‚Р»РµРЅС–СЃС‚СЊ',
                        '${reading.light.toStringAsFixed(0)} Р»Рє',
                        'РќРѕСЂРјР°: РґРѕ 900 Р»Рє',
                        Icons.wb_sunny_outlined,
                        reading.light > 900,
                        _history.map((v) => v.light).toList(),
                      ),
                    ];
                    if (narrow) {
                      return Column(
                        children: [for (final card in cards) ...[card, const SizedBox(height: 12)]],
                      );
                    }
                    return Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [for (final card in cards) Expanded(child: Padding(
                        padding: const EdgeInsets.only(right: 10),
                        child: card,
                      ))],
                    );
                  }),
                  if (alert) ...[
                    const SizedBox(height: 6),
                    Card(
                      color: const Color(0xFFFFE5DB),
                      child: const Padding(
                        padding: EdgeInsets.all(16),
                        child: Row(children: [
                          Icon(Icons.warning_amber_rounded, color: Color(0xFFB94E25)),
                          SizedBox(width: 10),
                          Expanded(child: Text('РЈРІР°РіР°! РћРґРёРЅ Р°Р±Рѕ РєС–Р»СЊРєР° РїРѕРєР°Р·РЅРёРєС–РІ РІРёР№С€Р»Рё Р·Р° РІСЃС‚Р°РЅРѕРІР»РµРЅС– РјРµР¶С–.')),
                        ]),
                      ),
                    ),
                  ],
                  const SizedBox(height: 12),
                  FilledButton.icon(
                    onPressed: () => setState(() => _paused = !_paused),
                    icon: Icon(_paused ? Icons.play_arrow : Icons.pause),
                    label: Text(_paused ? 'РџСЂРѕРґРѕРІР¶РёС‚Рё РјРѕРЅС–С‚РѕСЂРёРЅРі' : 'РџР°СѓР·Р°'),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'РћРЅРѕРІР»РµРЅРЅСЏ РєРѕР¶РЅС– 1,5 СЃРµРєСѓРЅРґРё В· ${_paused ? 'РїР°СѓР·Р°' : 'РѕРЅР»Р°Р№РЅ'}',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.grey.shade700),
                  ),
                  const SizedBox(height: 14),
                  _demoControls(),
                ],
              );
            },
          );
        },
      ),
    );
  }

  Widget _statePanel(IconData icon, String title, String detail) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Icon(icon, size: 66, color: const Color(0xFF176143)),
          const SizedBox(height: 14),
          Text(title, style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 8),
          Text(detail, textAlign: TextAlign.center),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: _reload,
            icon: const Icon(Icons.refresh),
            label: const Text('РЎРїСЂРѕР±СѓРІР°С‚Рё Р·РЅРѕРІСѓ'),
          ),
          const SizedBox(height: 10),
          _demoControls(),
        ]),
      ),
    );
  }

  Widget _topStatus(bool alert) => Row(children: [
    Expanded(
      child: Text('РџР°РЅРµР»СЊ РјРѕРЅС–С‚РѕСЂРёРЅРіСѓ', style: Theme.of(context).textTheme.titleLarge?.copyWith(
        fontWeight: FontWeight.bold,
        color: const Color(0xFF174A35),
      )),
    ),
    Chip(
      avatar: Icon(alert ? Icons.warning_amber : Icons.check_circle,
          color: alert ? Colors.deepOrange : const Color(0xFF228257), size: 18),
      label: Text(alert ? 'РџРѕРїРµСЂРµРґР¶РµРЅРЅСЏ' : 'РЈ РЅРѕСЂРјС–'),
    ),
  ]);

  Widget _sensorCard(String title, String value, String threshold, IconData icon,
      bool warning, List<double> history) {
    return Card(
      margin: EdgeInsets.zero,
      color: warning ? const Color(0xFFFFF1E9) : Colors.white,
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Icon(icon, color: warning ? Colors.deepOrange : const Color(0xFF237C57)),
            const SizedBox(width: 8),
            Expanded(child: Text(title, style: const TextStyle(fontWeight: FontWeight.w600))),
          ]),
          const SizedBox(height: 10),
          Text(value, style: const TextStyle(fontSize: 27, fontWeight: FontWeight.bold)),
          Text(threshold, style: TextStyle(color: Colors.grey.shade700, fontSize: 12)),
          const SizedBox(height: 14),
          SizedBox(
            height: 50,
            width: double.infinity,
            child: CustomPaint(
              painter: MiniGraphPainter(history, warning ? Colors.deepOrange : const Color(0xFF27946D)),
            ),
          ),
        ]),
      ),
    );
  }

  Widget _demoControls() {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const Text('Р РµР¶РёРјРё РґР»СЏ РїРµСЂРµРІС–СЂРєРё С‚Р° СЃРєСЂРёРЅС€РѕС‚С–РІ',
          style: TextStyle(fontSize: 12, color: Colors.black54)),
      const SizedBox(height: 6),
      Wrap(spacing: 8, children: [
        for (final mode in DemoMode.values)
          ChoiceChip(
            label: Text(switch (mode) {
              DemoMode.normal => 'Р”Р°РЅС–',
              DemoMode.empty => 'РџРѕСЂРѕР¶РЅСЊРѕ',
              DemoMode.error => 'РџРѕРјРёР»РєР°',
            }),
            selected: _mode == mode,
            onSelected: (_) {
              _mode = mode;
              _reload();
            },
          ),
      ]),
    ]);
  }
}

class MiniGraphPainter extends CustomPainter {
  MiniGraphPainter(this.values, this.lineColor);
  final List<double> values;
  final Color lineColor;

  @override
  void paint(Canvas canvas, Size size) {
    if (values.isEmpty) return;
    final minValue = values.reduce(math.min);
    final maxValue = values.reduce(math.max);
    final spread = math.max(1, maxValue - minValue);
    final path = Path();
    for (var i = 0; i < values.length; i++) {
      final x = values.length == 1 ? 0.0 : size.width * i / (values.length - 1);
      final y = size.height - 5 - (values[i] - minValue) / spread * (size.height - 10);
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }
    canvas.drawPath(path, Paint()
      ..color = lineColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.7
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round);
  }

  @override
  bool shouldRepaint(covariant MiniGraphPainter oldDelegate) => true;
}

class GreenhousePainter extends CustomPainter {
  GreenhousePainter({required this.alert});
  final bool alert;

  @override
  void paint(Canvas canvas, Size s) {
    final w = s.width;
    final h = s.height;
    final sun = Paint()..color = const Color(0xFFFFD86B);
    canvas.drawCircle(Offset(w * .81, h * .19), h * .10, sun);
    final ground = Paint()..color = const Color(0xFF82BC7B);
    canvas.drawRect(Rect.fromLTWH(0, h * .84, w, h * .16), ground);
    final house = Path()
      ..moveTo(w * .13, h * .84)
      ..lineTo(w * .13, h * .40)
      ..lineTo(w * .50, h * .12)
      ..lineTo(w * .87, h * .40)
      ..lineTo(w * .87, h * .84)
      ..close();
    canvas.drawPath(house, Paint()..color = const Color(0x88FFFFFF));
    canvas.drawPath(house, Paint()
      ..color = const Color(0xFF4E9987)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5
      ..strokeJoin = StrokeJoin.round);
    final frame = Paint()..color = const Color(0xAA4E9987)..strokeWidth = 2.5;
    canvas.drawLine(Offset(w * .50, h * .12), Offset(w * .50, h * .84), frame);
    canvas.drawLine(Offset(w * .13, h * .4), Offset(w * .87, h * .4), frame);
    canvas.drawLine(Offset(w * .13, h * .64), Offset(w * .87, h * .64), frame);
    for (final x in [.29, .43, .57, .71]) {
      final cx = w * x;
      final pot = Path()
        ..moveTo(cx - 15, h * .73)
        ..lineTo(cx + 15, h * .73)
        ..lineTo(cx + 11, h * .85)
        ..lineTo(cx - 11, h * .85)
        ..close();
      canvas.drawPath(pot, Paint()..color = const Color(0xFFB66A45));
      final stem = Paint()..color = const Color(0xFF267747)..strokeWidth = 3;
      canvas.drawLine(Offset(cx, h * .73), Offset(cx, h * .49), stem);
      canvas.drawOval(Rect.fromCenter(center: Offset(cx - 10, h * .60), width: 22, height: 11),
          Paint()..color = const Color(0xFF36995D));
      canvas.drawOval(Rect.fromCenter(center: Offset(cx + 10, h * .55), width: 22, height: 11),
          Paint()..color = const Color(0xFF58B368));
      canvas.drawOval(Rect.fromCenter(center: Offset(cx, h * .48), width: 16, height: 20),
          Paint()..color = const Color(0xFF60B865));
    }
    if (alert) {
      final p = Paint()..color = const Color(0xFFFF8855);
      canvas.drawCircle(Offset(w * .9, h * .12), 13, p);
      final tp = TextPainter(
        text: const TextSpan(text: '!', style: TextStyle(color: Colors.white, fontSize: 19, fontWeight: FontWeight.bold)),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(w * .9 - tp.width / 2, h * .12 - tp.height / 2));
    }
  }

  @override
  bool shouldRepaint(covariant GreenhousePainter oldDelegate) => oldDelegate.alert != alert;
}
