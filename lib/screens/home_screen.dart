import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/valve_provider.dart';
import '../services/mqtt_service.dart';
import '../services/weather_service.dart';
import '../models/weather_model.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  late Future<WeatherModel?> _weatherFuture; // Hava durumu verisini tutacak değişken

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat(reverse: true);
    
    // İnternetten hava durumunu çekme işlemini başlat
    _weatherFuture = WeatherService.fetchWeather();
    
    // Auto-connect to MQTT on launch
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<ValveProvider>().connectToBroker();
    });
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final valveProvider = context.watch<ValveProvider>();
    final isOpen = valveProvider.isValveOpen;
    final isConnected = valveProvider.isConnected;
    final isConnecting = valveProvider.isConnecting;

    return Scaffold(
      backgroundColor: Colors.grey[100],
      appBar: AppBar(
        title: const Text(
          'Akıllı Bahçe Kontrolü',
          style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white),
        ),
        centerTitle: true,
        backgroundColor: Colors.teal[700],
        elevation: 4,
        actions: [
          IconButton(
            icon: Icon(
              isConnected ? Icons.cloud_done : Icons.cloud_off,
              color: isConnected ? Colors.lightGreenAccent[400] : Colors.redAccent,
            ),
            tooltip: isConnected ? 'Bağlantı Aktif' : 'Yeniden Bağlan',
            onPressed: () {
              if (!isConnected && !isConnecting) {
                valveProvider.connectToBroker();
              } else if (isConnected) {
                valveProvider.disconnectFromBroker();
              }
            },
          ),
        ],
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // 1. Connection Status Card
              _buildConnectionStatusCard(valveProvider),
              const SizedBox(height: 20),

              // 2. YENİ EKLENEN: Hava Durumu Kartı (Akıllı Uyarı Sistemi)
              _buildWeatherCard(),
              const SizedBox(height: 20),

              // 3. Valve Visualization Area (Reactive Icon with Pulse)
              Expanded(
                child: Center(
                  child: AnimatedBuilder(
                    animation: _animationController,
                    builder: (context, child) {
                      final double pulseValue = isOpen ? 1.0 + (_animationController.value * 0.1) : 1.0;
                      return Transform.scale(
                        scale: pulseValue,
                        child: child,
                      );
                    },
                    child: Container(
                      width: 220,
                      height: 220,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: isOpen
                                ? Colors.teal.withOpacity(0.3)
                                : Colors.grey.withOpacity(0.2),
                            blurRadius: 30,
                            spreadRadius: 10,
                          )
                        ],
                        border: Border.all(
                          color: isOpen ? Colors.teal : Colors.grey[300]!,
                          width: 4,
                        ),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            isOpen ? Icons.water_drop : Icons.water_drop_outlined,
                            size: 90,
                            color: isOpen ? Colors.teal[600] : Colors.grey[400],
                          ),
                          const SizedBox(height: 12),
                          Text(
                            isOpen ? 'VANA AÇIK' : 'VANA KAPALI',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 1.2,
                              color: isOpen ? Colors.teal[800] : Colors.grey[600],
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            isOpen ? 'Su Akışı Aktif' : 'Su Akışı Durduruldu',
                            style: TextStyle(
                              fontSize: 12,
                              color: isOpen ? Colors.teal[500] : Colors.grey[500],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 32),

              // 4. Control Card with the Elegant Switch
              Card(
                elevation: 3,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                ),
                color: Colors.white,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 20.0),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Vana Açma / Kapama',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: Colors.grey[800],
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            isConnected 
                                ? (isOpen ? 'Kapatmak için kaydırın' : 'Açmak için kaydırın')
                                : 'Lütfen MQTT bağlantısını sağlayın',
                            style: TextStyle(
                              fontSize: 13,
                              color: Colors.grey[500],
                            ),
                          ),
                        ],
                      ),
                      Switch.adaptive(
                        value: isOpen,
                        activeColor: Colors.teal[600],
                        activeTrackColor: Colors.teal[100],
                        inactiveThumbColor: Colors.grey[400],
                        inactiveTrackColor: Colors.grey[200],
                        onChanged: isConnected
                            ? (value) {
                                valveProvider.toggleValve(value);
                              }
                            : null,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }

  /// Yeni Hava Durumu Kartı Widget'ı (Akıllı Uyarı Sistemi Entegreli)
  Widget _buildWeatherCard() {
    return FutureBuilder<WeatherModel?>(
      future: _weatherFuture,
      builder: (context, snapshot) {
        // Yükleniyor durumu
        if (snapshot.connectionState == ConnectionState.waiting) {
          return Card(
            elevation: 2,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
            child: const Padding(
              padding: EdgeInsets.all(20.0),
              child: Center(
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            ),
          );
        }

        // Hata veya Veri yok durumu
        if (snapshot.hasError || !snapshot.hasData || snapshot.data == null) {
          return Card(
            elevation: 2,
            color: Colors.orange[50],
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Row(
                children: [
                  Icon(Icons.cloud_off, color: Colors.orange[400]),
                  const SizedBox(width: 12),
                  const Text('Hava durumu bilgisi alınamadı.'),
                ],
              ),
            ),
          );
        }

        // Başarılı Veri Durumu
        final weather = snapshot.data!;
        
        // --- AKILLI UYARI MANTIĞI BAŞLANGICI ---
        String? warningMessage;
        MaterialColor warningColor = Colors.amber;
        IconData warningIcon = Icons.warning_amber_rounded;
        
        final desc = weather.description.toLowerCase();
        
        if (desc.contains('yağmur') || desc.contains('sağanak') || desc.contains('kar')) {
          warningMessage = 'Yağış bekleniyor. Sulama yapmanız önerilmez.';
          warningColor = Colors.blue;
          warningIcon = Icons.water_drop;
        } else if (weather.temperature > 35) {
          warningMessage = 'Hava çok sıcak! Su kaybını önlemek için akşam saatlerinde sulayın.';
          warningColor = Colors.orange;
          warningIcon = Icons.wb_sunny;
        } else if (weather.temperature < 5) {
          warningMessage = 'Don tehlikesi! Boruların zarar görmemesi için vanayı kapalı tutun.';
          warningColor = Colors.cyan;
          warningIcon = Icons.ac_unit;
        }
        // --- AKILLI UYARI MANTIĞI BİTİŞİ ---

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Card(
              elevation: 3,
              color: Colors.blue[50], // Gökyüzü mavisi
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 16.0),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          weather.cityName,
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: Colors.blue[900],
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          weather.description.toUpperCase(),
                          style: TextStyle(
                            fontSize: 13,
                            color: Colors.blue[700],
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                    Row(
                      children: [
                        Icon(Icons.thermostat, color: Colors.orange[700], size: 28),
                        Text(
                          '${weather.temperature.toStringAsFixed(1)}°C',
                          style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                            color: Colors.blue[900],
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            
            // Eğer bir uyarı varsa, hava durumu kartının hemen altına uyarı bandını ekle
            if (warningMessage != null) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                decoration: BoxDecoration(
                  color: warningColor.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: warningColor.withOpacity(0.5)),
                ),
                child: Row(
                  children: [
                    Icon(warningIcon, color: warningColor[700]),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        warningMessage,
                        style: TextStyle(
                          color: warningColor[900],
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        );
      },
    );
  }

  /// Builds a card displaying connection info and helpers
  Widget _buildConnectionStatusCard(ValveProvider provider) {
    Color cardColor;
    Color textColor;
    String statusText;
    IconData statusIcon;

    switch (provider.connectionStatus) {
      case MqttConnectionStatus.connected:
        cardColor = Colors.green[50]!;
        textColor = Colors.green[800]!;
        statusText = 'Bulut Sunucu Bağlantısı Aktif';
        statusIcon = Icons.check_circle_rounded;
        break;
      case MqttConnectionStatus.connecting:
        cardColor = Colors.orange[50]!;
        textColor = Colors.orange[800]!;
        statusText = 'Bağlantı kuruluyor...';
        statusIcon = Icons.sync_rounded;
        break;
      case MqttConnectionStatus.connectionFailed:
        cardColor = Colors.red[50]!;
        textColor = Colors.red[800]!;
        statusText = 'Bağlantı Hatası! İnternetinizi kontrol edin.';
        statusIcon = Icons.error_outline_rounded;
        break;
      case MqttConnectionStatus.disconnected:
      default:
        cardColor = Colors.grey[200]!;
        textColor = Colors.grey[800]!;
        statusText = 'Bağlantı Kesildi. Tekrar bağlanmak için tıklayın.';
        statusIcon = Icons.offline_bolt_outlined;
        break;
    }

    return InkWell(
      onTap: () {
        if (!provider.isConnected && !provider.isConnecting) {
          provider.connectToBroker();
        }
      },
      borderRadius: BorderRadius.circular(15),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
        decoration: BoxDecoration(
          color: cardColor,
          borderRadius: BorderRadius.circular(15),
          border: Border.all(
            color: textColor.withOpacity(0.3),
            width: 1,
          ),
        ),
        child: Row(
          children: [
            if (provider.connectionStatus == MqttConnectionStatus.connecting)
              SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  valueColor: AlwaysStoppedAnimation<Color>(textColor),
                ),
              )
            else
              Icon(statusIcon, color: textColor),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                statusText,
                style: TextStyle(
                  color: textColor,
                  fontWeight: FontWeight.w600,
                  fontSize: 14,
                ),
              ),
            ),
            if (!provider.isConnected && !provider.isConnecting)
              Icon(
                Icons.refresh,
                size: 18,
                color: textColor,
              )
          ],
        ),
      ),
    );
  }
}