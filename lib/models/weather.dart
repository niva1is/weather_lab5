class Weather {
  final String city;
  final double temp;
  final double feelsLike;
  final String description;
  final String icon;
  final int humidity;
  final double windSpeed;
  final int? pressure; // в мм рт. ст.
  final List<DailyForecast> forecast;

  Weather({
    required this.city,
    required this.temp,
    required this.feelsLike,
    required this.description,
    required this.icon,
    required this.humidity,
    required this.windSpeed,
    required this.pressure,
    required this.forecast,
  });

  factory Weather.fromJson(
    Map<String, dynamic> current,
    Map<String, dynamic> forecastJson,
  ) {
    final main = current['main'] as Map<String, dynamic>;
    final wind = current['wind'] as Map<String, dynamic>;
    final w = (current['weather'] as List).first as Map<String, dynamic>;

    final hPa = (main['pressure'] as num?)?.toDouble();
    final pressureMmHg = hPa != null ? (hPa * 0.750062).round() : null;

    // API отдает смещение города от UTC в сек
    final city = forecastJson['city'] as Map<String, dynamic>;
    final tzOffsetSeconds = (city['timezone'] as num).toInt();
    final tz = Duration(seconds: tzOffsetSeconds);

    final nowCity = DateTime.now().toUtc().add(tz);
    final todayKey = DateTime(nowCity.year, nowCity.month, nowCity.day);

    // прогноз собирается по местным датам поселения
    final list = (forecastJson['list'] as List).cast<Map<String, dynamic>>();
    final byDay = <DateTime, List<Map<String, dynamic>>>{};
    for (final item in list) {
      final dtUtc = DateTime.fromMillisecondsSinceEpoch(
        (item['dt'] as int) * 1000,
        isUtc: true,
      );
      final cityTime = dtUtc.add(tz);
      final key = DateTime(cityTime.year, cityTime.month, cityTime.day);
      byDay.putIfAbsent(key, () => []).add(item);
    }

    final days = <DailyForecast>[];
    byDay.forEach((dayKey, items) {
      final temps =
          items
              .map((i) => ((i['main'] as Map)['temp'] as num).toDouble())
              .toList()
            ..sort();

      final isToday = dayKey == todayKey;

      // для следующих дней берем первый слот с пометкой дня
      final pick = isToday
          ? items.first
          : items.firstWhere((i) {
              final w = (i['weather'] as List).first as Map<String, dynamic>;
              return (w['icon'] as String).endsWith('d');
            }, orElse: () => items.first);

      final forecastWeather =
          (pick['weather'] as List).first as Map<String, dynamic>;

      days.add(
        DailyForecast(
          date: dayKey,
          minTemp: temps.first,
          maxTemp: temps.last,
          icon: forecastWeather['icon'] as String,
          description: forecastWeather['description'] as String,
        ),
      );
    });
    days.sort((a, b) => a.date.compareTo(b.date));

    return Weather(
      city: current['name'] as String,
      temp: (main['temp'] as num).toDouble(),
      feelsLike: (main['feels_like'] as num).toDouble(),
      description: w['description'] as String,
      icon: w['icon'] as String,
      humidity: (main['humidity'] as num).toInt(),
      windSpeed: (wind['speed'] as num).toDouble(),
      pressure: pressureMmHg,
      forecast: days.take(5).toList(),
    );
  }
}

class DailyForecast {
  final DateTime date;
  final double minTemp;
  final double maxTemp;
  final String icon;
  final String description;

  DailyForecast({
    required this.date,
    required this.minTemp,
    required this.maxTemp,
    required this.icon,
    required this.description,
  });
}
