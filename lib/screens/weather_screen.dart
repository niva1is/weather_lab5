import 'package:flutter/material.dart';

import '../models/weather.dart';
import '../repository/favorites_storage.dart';
import '../repository/weather_api_client.dart';
import '../repository/weather_repository.dart';

enum WeatherStatus { idle, loading, success, empty, error }

class WeatherScreen extends StatefulWidget {
  const WeatherScreen({super.key});

  @override
  State<WeatherScreen> createState() => WeatherScreenState();
}

class WeatherScreenState extends State<WeatherScreen> {
  final cityController = TextEditingController();
  final repository = WeatherRepository();
  final favoritesStorage = FavoritesStorage();

  WeatherStatus status = WeatherStatus.idle;
  Weather? weather;
  String errorMessage = '';
  String currentCity = '';
  List<String> favorites = [];

  @override
  void initState() {
    super.initState();
    loadFavorites();
    search('Москва');
  }

  Future<void> loadFavorites() async {
    final list = await favoritesStorage.load();
    if (mounted) setState(() => favorites = list);
  }

  Future<void> search(String city) async {
    final query = city.trim();
    currentCity = query;
    cityController.text = query;

    if (query.isEmpty) {
      setState(() {
        status = WeatherStatus.empty;
        errorMessage = 'Введите название города';
      });
      return;
    }

    setState(() => status = WeatherStatus.loading);

    try {
      final w = await repository.getWeather(query);
      if (!mounted) return;
      setState(() {
        weather = w;
        status = WeatherStatus.success;
      });
    } on CityNotFoundException {
      showSearchError('Город не найден');
    } on ServerException catch (e) {
      showSearchError('Ошибка сервера: ${e.code}');
    } on NetworkException {
      showSearchError('Нет соединения с интернетом');
    } catch (e) {
      showSearchError('Неизвестная ошибка');
    }
  }

  void showSearchError(String message) {
    if (!mounted) return;
    setState(() {
      status = WeatherStatus.error;
      errorMessage = message;
    });
  }

  Future<void> toggleFavorite() async {
    if (currentCity.isEmpty) return;
    final list = favorites.toList();
    list.contains(currentCity)
        ? list.remove(currentCity)
        : list.add(currentCity);
    await saveFavorites(list);
  }

  Future<void> saveFavorites(List<String> list) async {
    await favoritesStorage.save(list);
    if (mounted) setState(() => favorites = list);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            buildSearchBar(),
            if (favorites.isNotEmpty) buildFavoriteChips(),
            Expanded(child: buildBody()),
          ],
        ),
      ),
    );
  }

  Widget buildSearchBar() {
    final isFav = favorites.contains(currentCity);
    return Padding(
      padding: const EdgeInsets.all(12),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: cityController,
              decoration: const InputDecoration(
                hintText: 'Введите город',
                prefixIcon: Icon(Icons.location_on_outlined),
                border: OutlineInputBorder(),
                contentPadding: EdgeInsets.symmetric(vertical: 0),
              ),
              onSubmitted: search,
            ),
          ),
          IconButton(
            tooltip: 'Найти',
            icon: const Icon(Icons.search),
            onPressed: () => search(cityController.text),
          ),
          IconButton(
            tooltip: isFav ? 'Убрать из избранного' : 'В избранное',
            icon: Icon(
              isFav ? Icons.star : Icons.star_border,
              color: isFav ? Colors.amber : null,
            ),
            onPressed: toggleFavorite,
          ),
        ],
      ),
    );
  }

  Widget buildFavoriteChips() {
    return SizedBox(
      height: 42,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        itemCount: favorites.length,
        separatorBuilder: (listContext, separatorIndex) =>
            const SizedBox(width: 8),
        itemBuilder: (listContext, i) {
          final city = favorites[i];
          return InputChip(
            avatar: const Icon(Icons.star, size: 16, color: Colors.amber),
            label: Text(city),
            onPressed: () => search(city),
            onDeleted: () async {
              final list = favorites.toList()..remove(city);
              await saveFavorites(list);
            },
          );
        },
      ),
    );
  }

  Widget buildBody() {
    switch (status) {
      case WeatherStatus.idle:
        return const SizedBox.shrink();
      case WeatherStatus.loading:
        return const Center(child: CircularProgressIndicator());
      case WeatherStatus.empty:
      case WeatherStatus.error:
        return MessageView(
          text: errorMessage,
          onRetry: () => search(cityController.text),
        );
      case WeatherStatus.success:
        return WeatherContent(weather: weather!);
    }
  }
}

class WeatherContent extends StatelessWidget {
  final Weather weather;
  const WeatherContent({super.key, required this.weather});

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 12),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF4A90E2), Color(0xFF2C5F9E)],
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
              ),
              borderRadius: BorderRadius.circular(24),
            ),
            child: Column(
              children: [
                Text(
                  weather.city,
                  style: const TextStyle(fontSize: 22, color: Colors.white),
                ),
                Image.network(
                  'https://openweathermap.org/img/wn/${weather.icon}@4x.png',
                  height: 100,
                  errorBuilder: (imageContext, error, stackTrace) =>
                      const SizedBox(height: 100),
                ),
                Text(
                  '${weather.temp > 0 ? '+' : ''}${weather.temp.round()}°',
                  style: const TextStyle(
                    fontSize: 64,
                    color: Colors.white,
                    fontWeight: FontWeight.w200,
                  ),
                ),
                Text(
                  weather.description,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.white70, fontSize: 16),
                ),
                const SizedBox(height: 6),
                Text(
                  'Ощущается как ${weather.feelsLike.round()}°',
                  style: const TextStyle(color: Colors.white54, fontSize: 13),
                ),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    Metric(
                      icon: Icons.water_drop_outlined,
                      label: 'Влажность',
                      value: '${weather.humidity}%',
                    ),
                    Metric(
                      icon: Icons.air,
                      label: 'Ветер',
                      value: '${weather.windSpeed.toStringAsFixed(1)} м/с',
                    ),
                    if (weather.pressure != null)
                      Metric(
                        icon: Icons.speed,
                        label: 'Давление',
                        value: '${weather.pressure} мм',
                      ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          const Text(
            'Прогноз на 5 дней',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 8),
          ...weather.forecast.map((d) => ForecastTile(day: d)),
        ],
      ),
    );
  }
}

class Metric extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const Metric({
    super.key,
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Icon(icon, color: Colors.white70, size: 22),
        const SizedBox(height: 4),
        Text(
          label,
          style: const TextStyle(color: Colors.white54, fontSize: 12),
        ),
        Text(
          value,
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}

class ForecastTile extends StatelessWidget {
  final DailyForecast day;
  const ForecastTile({super.key, required this.day});

  static const months = [
    '',
    'янв',
    'фев',
    'мар',
    'апр',
    'мая',
    'июн',
    'июл',
    'авг',
    'сен',
    'окт',
    'ноя',
    'дек',
  ];

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 4),
      leading: Image.network(
        'https://openweathermap.org/img/wn/${day.icon}.png',
        width: 40,
        height: 40,
        errorBuilder: (imageContext, error, stackTrace) =>
            const SizedBox(width: 40, height: 40),
      ),
      title: Text('${day.date.day} ${months[day.date.month]}'),
      subtitle: Text(
        day.description,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      trailing: Text(
        '${day.minTemp.round()}° / ${day.maxTemp.round()}°',
        style: const TextStyle(fontWeight: FontWeight.w600),
      ),
    );
  }
}

class MessageView extends StatelessWidget {
  final String text;
  final VoidCallback onRetry;

  const MessageView({super.key, required this.text, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.cloud_off, size: 56, color: Colors.grey),
            const SizedBox(height: 16),
            Text(text, textAlign: TextAlign.center),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh),
              label: const Text('Повторить'),
            ),
          ],
        ),
      ),
    );
  }
}
