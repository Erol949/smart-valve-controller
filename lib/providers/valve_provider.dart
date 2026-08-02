import 'package:flutter/material.dart';
import '../services/mqtt_service.dart';

class ValveProvider extends ChangeNotifier {
  final MqttService _mqttService;
  
  // State variables
  bool _isValveOpen = false;
  int _waterLevel = 45; // YENİ EKLENDİ: Su seviyesi değişkeni (başlangıç olarak 45)
  MqttConnectionStatus _connectionStatus = MqttConnectionStatus.disconnected;
  
  // Constants
  final String _valveControlTopic = 'vana/kontrol'; // Emir vereceğimiz kanal
  final String _valveStatusTopic = 'vana/durum';    // ESP32'nin durum bildireceği gerçek kanal
  final String _waterLevelTopic = 'yalak/su_seviyesi'; // YENİ EKLENDİ: Su seviyesini dinleyeceğimiz kanal

  ValveProvider({MqttService? mqttService}) 
      : _mqttService = mqttService ?? MqttService() {
    _init();
  }

  // Getters
  bool get isValveOpen => _isValveOpen;
  int get waterLevel => _waterLevel; // YENİ EKLENDİ: Arayüzün okuyacağı değer
  MqttConnectionStatus get connectionStatus => _connectionStatus;
  bool get isConnected => _connectionStatus == MqttConnectionStatus.connected;
  bool get isConnecting => _connectionStatus == MqttConnectionStatus.connecting;

  /// Initializes MQTT service and sets up state listeners
  void _init() {
    _mqttService.onStatusChanged = (status) {
      _connectionStatus = status;
      notifyListeners();

      // Bağlantı kurulduğunda kanallara abone ol
      if (status == MqttConnectionStatus.connected) {
        _mqttService.subscribe(_valveStatusTopic);
        _mqttService.subscribe(_waterLevelTopic); // YENİ EKLENDİ: Su seviyesi kanalına abone ol
      }
    };

    _mqttService.onMessageReceived = (topic, message) {
      // Sadece 'vana/durum' kanalından (ESP32'den) gelen gerçek cevapları dikkate al
      if (topic == _valveStatusTopic) {
        _handleValveMessage(message);
      } 
      // YENİ EKLENDİ: Su seviyesi kanalından ('yalak/su_seviyesi') mesaj gelirse
      else if (topic == _waterLevelTopic) {
        _handleWaterLevelMessage(message);
      }
    };
  }

  /// Initiates connection to MQTT Broker
  Future<void> connectToBroker() async {
    await _mqttService.connect();
  }

  /// Disconnects from MQTT Broker
  void disconnectFromBroker() {
    _mqttService.disconnect();
  }

  /// Changes the state of the valve by publishing MQTT message
  /// 
  /// Sending '1' opens the valve (Açık)
  /// Sending '0' closes the valve (Kapalı)
  void toggleValve(bool value) {
    if (!isConnected) {
      debugPrint('ValveProvider: Cannot toggle valve, MQTT is disconnected.');
      return;
    }

    // Command to send
    final command = value ? '1' : '0';
    
    // DİKKAT: İyimser (yalancı) arayüz güncellemesini buradan tamamen kaldırdık!
    // Arayüz artık kendi kendine yeşil olmayacak. ESP32'den onay bekleyecek.

    // Publish command
    _mqttService.publish(_valveControlTopic, command, retain: false);
  }

  /// Helper to process incoming valve messages
  void _handleValveMessage(String message) {
    // If we receive '1', valve is active/open. If '0', it is inactive/closed.
    if (message == '1') {
      if (!_isValveOpen) {
        _isValveOpen = true;
        notifyListeners();
      }
    } else if (message == '0') {
      if (_isValveOpen) {
        _isValveOpen = false;
        notifyListeners();
      }
    }
  }

  /// YENİ EKLENDİ: ESP32'den gelen su seviyesi verisini işleme
  void _handleWaterLevelMessage(String message) {
    // Gelen mesajı (örn: "48") tam sayıya çevirmeye çalış
    final parsedLevel = int.tryParse(message);
    
    // Eğer gelen değer gerçekten bir sayıysa ve mevcut değerden farklıysa güncelle
    if (parsedLevel != null && parsedLevel != _waterLevel) {
      _waterLevel = parsedLevel; 
      notifyListeners(); // Arayüze "Su seviyesi değişti, ekranı yeniden çiz!" diye bağır
    }
  }

  @override
  void dispose() {
    _mqttService.disconnect();
    super.dispose();
  }
}