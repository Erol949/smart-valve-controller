import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import '../models/weather_model.dart';

class WeatherService {
  // NOT: Buradaki API anahtarı geçici bir örnektir. 
  // Gerçek kullanım için openweathermap.org'dan ücretsiz kendi anahtarını alman gerekebilir.
  static const String _apiKey = '3d508344a02fbbc66639df8d2fc5fc55'; 
  
  // Şehir olarak Burdur, dil olarak Türkçe (lang=tr) ve birim olarak Santigrat (units=metric) seçtik.
  static const String _city = 'Burdur,TR';
  static const String _baseUrl = 'https://api.openweathermap.org/data/2.5/weather';

  /// İnternetten anlık hava durumunu çeken fonksiyon
  static Future<WeatherModel?> fetchWeather() async {
    try {
      final uri = Uri.parse('$_baseUrl?q=$_city&appid=$_apiKey&units=metric&lang=tr');
      final response = await http.get(uri);

      if (response.statusCode == 200) {
        // Gelen veriyi parse et ve modele dönüştür
        final data = json.decode(response.body);
        return WeatherModel.fromJson(data);
      } else {
        debugPrint('Hava durumu çekilemedi. Hata Kodu: ${response.statusCode}');
        return null;
      }
    } catch (e) {
      debugPrint('Hava durumu servisi hatası: $e');
      return null;
    }
  }
}