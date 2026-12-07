import '../models/weather.dart';
import 'weather_api_client.dart';

class WeatherRepository {
  final client = WeatherApiClient();

  Future<Weather> getWeather(String city) async {
    final current = await client.getCurrent(city);
    final forecast = await client.getForecast(city);
    return Weather.fromJson(current, forecast);
  }
}
