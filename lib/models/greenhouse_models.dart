// Моделі даних розумної теплиці.
enum SensorKind { temperature, humidity, light }

class SensorInfo {
  const SensorInfo({
    required this.kind,
    required this.name,
    required this.unit,
  });

  final SensorKind kind;
  final String name;
  final String unit;
}

class SensorLimit {
  const SensorLimit({required this.min, required this.max});

  final double min;
  final double max;

  bool isExceeded(double value) => value < min || value > max;
}

class SensorReading {
  const SensorReading({
    required this.kind,
    required this.value,
    required this.timestamp,
  });

  final SensorKind kind;
  final double value;
  final DateTime timestamp;
}

class DaySummary {
  const DaySummary({
    required this.averageTemperature,
    required this.averageHumidity,
    required this.averageLight,
  });

  final double averageTemperature;
  final double averageHumidity;
  final double averageLight;
}

class GreenhouseData {
  const GreenhouseData({
    required this.sensors,
    required this.limits,
    required this.summary,
  });

  final List<SensorInfo> sensors;
  final Map<SensorKind, SensorLimit> limits;
  final DaySummary summary;
}
