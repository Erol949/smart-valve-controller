import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/valve_provider.dart';
import '../services/weather_service.dart';
import '../models/weather_model.dart';
import '../dashboard_page.dart'; // YENİ EKLENEN CLAUDE ARAYÜZÜ

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

// Eski animasyon mixin'lerini sildik, çünkü yeni tasarım kendi animasyonlarını yönetiyor.
class _HomeScreenState extends State<HomeScreen> {
  late Future<WeatherModel?> _weatherFuture;

  @override
  void initState() {
    super.initState();
    
    // İnternetten hava durumunu çekme işlemini başlat
    _weatherFuture = WeatherService.fetchWeather();
    
    // Uygulama açılır açılmaz MQTT'ye otomatik bağlan
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<ValveProvider>().connectToBroker();
    });
  }

  @override
  Widget build(BuildContext context) {
    // ValveProvider üzerinden MQTT'den gelen verileri dinliyoruz
    final valveProvider = context.watch<ValveProvider>();
    final isOpen = valveProvider.isValveOpen;
    final isConnected = valveProvider.isConnected;

    // Arayüzü oluşturmadan önce Hava Durumu verisini bekliyoruz
    return FutureBuilder<WeatherModel?>(
      future: _weatherFuture,
      builder: (context, snapshot) {
        
        // --- AKILLI UYARI VE HAVA DURUMU MANTIĞI ---
        String smartSuggestion = "Hava durumu analizi yapılıyor...";

        if (snapshot.connectionState == ConnectionState.done) {
          if (snapshot.hasError || !snapshot.hasData || snapshot.data == null) {
            smartSuggestion = "Hava durumu bilgisi alınamadı. Lütfen sistemi manuel kontrol edin.";
          } else {
            final weather = snapshot.data!;
            final desc = weather.description.toLowerCase();
            
            // Senin kurduğun harika mantığı doğrudan yazıya çevirdik
            if (desc.contains('yağmur') || desc.contains('sağanak') || desc.contains('kar')) {
              smartSuggestion = 'Yağış bekleniyor. Sulama yapmanız önerilmez.';
            } else if (weather.temperature > 35) {
              smartSuggestion = 'Hava çok sıcak (${weather.temperature.toStringAsFixed(1)}°C)! Su kaybını önlemek için akşam saatlerinde sulayın.';
            } else if (weather.temperature < 5) {
              smartSuggestion = 'Don tehlikesi (${weather.temperature.toStringAsFixed(1)}°C)! Boruların zarar görmemesi için vanayı kapalı tutun.';
            } else {
              smartSuggestion = 'Hava koşulları normal (${weather.temperature.toStringAsFixed(1)}°C). Otomatik su seviyesi takibi aktif.';
            }
          }
        }

        // --- CLAUDE'UN TASARIMINI ÇAĞIRMA (WIRING) ---
        // --- CLAUDE'UN TASARIMINI ÇAĞIRMA (WIRING) ---
        return SmartTroughDashboard(
          currentWaterLevel: valveProvider.waterLevel, 
          isValveOpen: isOpen,
          
          // isOnline yerine Claude'un belirlediği ismi kullandık:
          isSystemOnline: isConnected, 
          
          smartSuggestionText: smartSuggestion,
          
          // (bool yeniDurum) yerine () kullandık çünkü Claude böyle tasarlamış:
          onToggleValve: () { 
            if (isConnected) {
              // yeniDurum yerine mevcut durumun tersini (!isOpen) gönderiyoruz
              valveProvider.toggleValve(!isOpen); 
            } else {
              valveProvider.connectToBroker();
            }
          },
        );
      },
    );
  }
}