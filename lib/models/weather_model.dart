class WeatherModel {
  final double temperature; // Sıcaklık
  final String description; // Hava durumu açıklaması (Açık, Yağmurlu vs.)
  final String cityName;    // Şehir Adı

  WeatherModel({
    required this.temperature,
    required this.description,
    required this.cityName,
  });

  // İnternetten gelen karmaşık JSON verisini bizim modele çeviren fabrika
  factory WeatherModel.fromJson(Map<String, dynamic> json) {
    return WeatherModel(
      temperature: json['main']['temp'].toDouble(),
      description: json['weather'][0]['description'],
      cityName: json['name'],
    );
  }
}