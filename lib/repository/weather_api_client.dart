import 'dart:convert';

import 'package:http/http.dart' as http;

import '../secrets.dart';

const baseUrl = 'https://api.openweathermap.org/data/2.5';

class WeatherApiClient {
  Future<Map<String, dynamic>> getCurrent(String city) =>
      getJson('/weather', city);

  Future<Map<String, dynamic>> getForecast(String city) =>
      getJson('/forecast', city);

  Future<Map<String, dynamic>> getJson(String path, String city) async {
    final uri = Uri.parse(
      '$baseUrl$path?q=${Uri.encodeComponent(city)}'
      '&appid=$apiKey&units=metric&lang=ru',
    );

    http.Response res;
    try {
      res = await http.get(uri).timeout(const Duration(seconds: 10));
    } catch (e) {
      throw NetworkException();
    }

    if (res.statusCode == 404) throw CityNotFoundException();
    if (res.statusCode != 200) throw ServerException(res.statusCode);

    return jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
  }
}

class CityNotFoundException implements Exception {}

class ServerException implements Exception {
  final int code;
  ServerException(this.code);
}

class NetworkException implements Exception {}
