import 'dart:async';
import 'dart:math';

import '../models/greenhouse_models.dart';

/// Імітація мережевих запитів і показань датчиків без HTTP.
class FakeGreenhouseService {
  FakeGreenhouseService({double failureRate = 0, Random? random})
      : _random = random ?? Random(),
        _failureRate = failureRate {
    if (failureRate < 0 || failureRate > 1) {
      throw ArgumentError.value(failureRate, 'failureRate', 'Має бути від 0 до 1');
    }
  }

  final Random _random;
  double _failureRate;
  Timer? _timer;
  bool _disposed = false;

  final Map<SensorKind, StreamController<SensorReading>> _streams = {
    for (final kind in SensorKind.values)
      kind: StreamController<SensorReading>.broadcast(),
  };

  double get failureRate => _failureRate;
  bool get isRunning => _timer?.isActive ?? false;

  void setFailureRate(double rate) {
    if (rate < 0 || rate > 1) {
      throw ArgumentError.value(rate, 'rate', 'Має бути від 0 до 1');
    }
    _failureRate = rate;
  }

  Future<T> _request<T>(T Function() response, {int delayMs = 650}) async {
    await Future<void>.delayed(Duration(milliseconds: delayMs));
    if (_random.nextDouble() < _failureRate) {
      throw StateError('Сервер тимчасово недоступний');
    }
    return response();
  }

  Future<List<SensorInfo>> fetchSensors({bool empty = false}) => _request(
    () => empty
        ? <SensorInfo>[]
        : const <SensorInfo>[
            SensorInfo(kind: SensorKind.temperature, name: 'Температура', unit: '°C'),
            SensorInfo(kind: SensorKind.humidity, name: 'Вологість', unit: '%'),
            SensorInfo(kind: SensorKind.light, name: 'Освітленість', unit: 'лк'),
          ],
    delayMs: 700,
  );

  Future<Map<SensorKind, SensorLimit>> fetchLimits() => _request(
    () => const <SensorKind, SensorLimit>{
      SensorKind.temperature: SensorLimit(min: 18, max: 29),
      SensorKind.humidity: SensorLimit(min: 40, max: 80),
      SensorKind.light: SensorLimit(min: 300, max: 800),
    },
    delayMs: 850,
  );

  Future<DaySummary> fetchSummary() => _request(
    () => const DaySummary(
      averageTemperature: 24.2,
      averageHumidity: 61.5,
      averageLight: 580,
    ),
    delayMs: 900,
  );

  /// Три запити одночасно та спільний тайм-аут 3 секунди.
  Future<GreenhouseData> loadInitialData({bool empty = false}) async {
    final results = await Future.wait<Object>([
      fetchSensors(empty: empty),
      fetchLimits(),
      fetchSummary(),
    ]).timeout(const Duration(seconds: 3));

    return GreenhouseData(
      sensors: results[0] as List<SensorInfo>,
      limits: results[1] as Map<SensorKind, SensorLimit>,
      summary: results[2] as DaySummary,
    );
  }

  Stream<SensorReading> readingsOf(SensorKind kind) => _streams[kind]!.stream;

  void startUpdates() {
    if (_disposed || isRunning) return;
    _timer = Timer.periodic(const Duration(milliseconds: 1500), (_) {
      for (final kind in SensorKind.values) {
        final controller = _streams[kind]!;
        if (_random.nextDouble() < _failureRate) {
          // Помилка лише цього датчика; потік не закривається.
          controller.addError(StateError('Датчик тимчасово недоступний'));
          continue;
        }
        controller.add(SensorReading(
          kind: kind,
          value: _nextValue(kind),
          timestamp: DateTime.now(),
        ));
      }
    });
  }

  /// Справді зупиняє джерело подій, а не лише їх відображення.
  void pauseUpdates() {
    _timer?.cancel();
    _timer = null;
  }

  void resumeUpdates() => startUpdates();

  /// Для наочного показу перевищення порога на захисті.
  void simulateThresholdAlert() {
    if (_disposed) return;
    _streams[SensorKind.temperature]!.add(SensorReading(
      kind: SensorKind.temperature,
      value: 34,
      timestamp: DateTime.now(),
    ));
  }

  double _nextValue(SensorKind kind) {
    switch (kind) {
      case SensorKind.temperature:
        return 21 + _random.nextDouble() * 10;
      case SensorKind.humidity:
        return 42 + _random.nextDouble() * 42;
      case SensorKind.light:
        return 320 + _random.nextDouble() * 530;
    }
  }

  void dispose() {
    if (_disposed) return;
    _disposed = true;
    pauseUpdates();
    for (final controller in _streams.values) {
      unawaited(controller.close());
    }
  }
}
