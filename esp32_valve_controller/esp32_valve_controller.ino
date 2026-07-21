/**
 * ESP32 Vana Kontrol Sistemi
 * 
 * Bu yazılım, ESP32 mikrodenetleyicisi üzerinde Wi-Fi ve MQTT bağlantılarını kurar.
 * "vana/kontrol" konusuna (topic) abone olarak gelen komutlara göre GPIO 12 pinine bağlı
 * vana tetikleyici röleyi kontrol eder.
 * 
 * Özellikler:
 * - Engellemeyen (Non-blocking) Wi-Fi ve MQTT otomatik yeniden bağlanma (reconnect) algoritması.
 * - GPIO 12 kontrolü ('1' -> HIGH, '0' -> LOW).
 * - "vana/durum" konusu üzerinden vana durumunun geri bildirilmesi.
 * - Seri port üzerinden detaylı hata ayıklama (debug) çıktıları.
 * 
 * Gerekli Kütüphaneler:
 * - PubSubClient (Nick O'Leary) - Arduino IDE Kütüphane Yöneticisi'nden kurulabilir.
 */

#include <WiFi.h>
#include <PubSubClient.h>

// ==========================================
// KONFİGÜRASYON AYARLARI
// ==========================================

// Wi-Fi Ağ Ayarları
const char* ssid = "Manifest";             // Wi-Fi Ağ Adınız
const char* password = "A984@urk";     // Wi-Fi Şifreniz

// MQTT Broker Ayarları (Yerel Mosquitto Broker)
const char* mqtt_server = "172.20.10.3";       // Yerel Mosquitto Broker IP Adresi (Örn: 192.168.1.x)
const int mqtt_port = 1883;                      // Standart MQTT Portu

// Donanım Ayarları
const int VALVE_PIN = 12;                        // Vana Tetikleyici Röle GPIO Pini

// ==========================================
// GLOBAL DEĞİŞKENLER VE NESNELER
// ==========================================

WiFiClient espClient;
PubSubClient client(espClient);

// Zamanlayıcı Değişkenleri (Non-blocking yapı için)
unsigned long lastMqttReconnectAttempt = 0;
const unsigned long mqttReconnectInterval = 5000; // MQTT yeniden bağlanma deneme sıklığı (5 saniye)

unsigned long lastWifiCheck = 0;
const unsigned long wifiCheckInterval = 10000;    // Wi-Fi durum kontrol sıklığı (10 saniye)

// ==========================================
// FONKSİYON PROTOTİPLERİ
// ==========================================
void setupWifi();
void callback(char* topic, byte* payload, unsigned int length);
boolean reconnectMqtt();
void checkConnections();

// ==========================================
// SETUP (BAŞLANGIÇ)
// ==========================================
void setup() {
  // Seri haberleşmeyi başlat
  Serial.begin(115200);
  delay(500);
  Serial.println("\n=== ESP32 Vana Kontrol Sistemi Baslatiliyor ===");

  // GPIO Pin Ayarları
  pinMode(VALVE_PIN, OUTPUT);
  digitalWrite(VALVE_PIN, LOW); // Güvenlik için başlangıçta vana kapalı (LOW)
  Serial.println("GPIO 12 (Vana Kontrol Pini) OUTPUT olarak ayarlandi ve LOW yapildi.");

  // Wi-Fi Bağlantısını Kur
  setupWifi();

  // MQTT İstemci Ayarları
  client.setServer(mqtt_server, mqtt_port);
  client.setCallback(callback);
}

// ==========================================
// LOOP (ANA DÖNGÜ)
// ==========================================
void loop() {
  // Bağlantıları engellemeden (non-blocking) kontrol et
  checkConnections();

  // Eğer MQTT bağlıysa istemci döngüsünü çalıştır (gelen paketleri işler)
  if (client.connected()) {
    client.loop();
  }

  // BURAYA DİĞER ENGELLEMEYEN (NON-BLOCKING) KODLARINIZI YAZABİLİRSİNİZ
  // delay() kullanmaktan kaçının, millis() tabanlı zamanlama kullanın.
}

// ==========================================
// YARDIMCI FONKSİYONLAR
// ==========================================

/**
 * Wi-Fi bağlantısını başlatan fonksiyon
 */
void setupWifi() {
  Serial.println();
  Serial.print("Wi-Fi agina baglaniliyor: ");
  Serial.println(ssid);

  // ESP32'nin otomatik yeniden bağlanma özelliklerini aktif et
  WiFi.setAutoReconnect(true);
  WiFi.persistent(true);

  // Wi-Fi modunu istasyon (station) olarak ayarla
  WiFi.mode(WIFI_STA);
  WiFi.begin(ssid, password);

  // İlk bağlantı için kısa bir süre bekleyelim (bloklamayı azaltmak için loop içinde takip edilecek)
  int attempts = 0;
  while (WiFi.status() != WL_CONNECTED && attempts < 20) {
    delay(250);
    Serial.print(".");
    attempts++;
  }

  if (WiFi.status() == WL_CONNECTED) {
    Serial.println("\nWi-Fi Baglantisi Basarili!");
    Serial.print("IP Adresi: ");
    Serial.println(WiFi.localIP());
  } else {
    Serial.println("\nWi-Fi baglantisi hemen kurulamadi. Arka planda baglanmaya devam edilecek.");
  }
}

/**
 * MQTT Broker'dan mesaj geldiğinde tetiklenen callback fonksiyonu
 */
void callback(char* topic, byte* payload, unsigned int length) {
  Serial.print("\nMesaj alindi [");
  Serial.print(topic);
  Serial.print("]: ");

  // Gelen veriyi String formatına dönüştür
  String message = "";
  for (unsigned int i = 0; i < length; i++) {
    message += (char)payload[i];
  }
  Serial.println(message);

  // "vana/kontrol" konusundan gelen veriyi işle
  if (String(topic) == "vana/kontrol") {
    if (message == "1") {
      digitalWrite(VALVE_PIN, HIGH);
      Serial.println(">>> VANA AKTIF EDILDI (GPIO 12 -> HIGH)");
      // Durumu geri bildirmek için "vana/durum" konusuna publish yap
      if (client.connected()) {
        client.publish("vana/durum", "1", true); // Retained mesaj olarak gönder
      }
    } 
    else if (message == "0") {
      digitalWrite(VALVE_PIN, LOW);
      Serial.println(">>> VANA PASIF EDILDI (GPIO 12 -> LOW)");
      // Durumu geri bildirmek için "vana/durum" konusuna publish yap
      if (client.connected()) {
        client.publish("vana/durum", "0", true); // Retained mesaj olarak gönder
      }
    }
    else {
      Serial.println("Gecersiz komut! Sadece '1' veya '0' kabul edilir.");
    }
  }
}

/**
 * MQTT Broker'a engellemeyen (non-blocking) şekilde bağlanmayı deneyen fonksiyon
 */
boolean reconnectMqtt() {
  Serial.print("MQTT baglantisi deneniyor...");
  
  // ESP32 için benzersiz bir Client ID oluştur (MAC adresi tabanlı)
  String clientId = "ESP32_Valve_";
  clientId += String(random(0xffff), HEX);

  // Bağlanmayı dene
  if (client.connect(clientId.c_str())) {
    Serial.println(" BAGLANDI!");
    
    // Bağlantı başarılı olduğunda "vana/kontrol" konusuna abone ol
    client.subscribe("vana/kontrol");
    Serial.println("'vana/kontrol' konusuna abone olundu.");

    // Mevcut vana durumunu "vana/durum" konusuna bildir
    String currentStatus = (digitalRead(VALVE_PIN) == HIGH) ? "1" : "0";
    client.publish("vana/durum", currentStatus.c_str(), true);
    
    return true;
  } else {
    Serial.print(" BASARISIZ! Hata Kodu (rc) = ");
    Serial.print(client.state());
    Serial.println(". Bir sonraki deneme 5 saniye sonra.");
    return false;
  }
}

/**
 * Wi-Fi ve MQTT bağlantı durumlarını periyodik ve engellemeyen (non-blocking) şekilde denetleyen fonksiyon
 */
void checkConnections() {
  unsigned long now = millis();

  // 1. Wi-Fi Bağlantı Kontrolü
  if (WiFi.status() != WL_CONNECTED) {
    if (now - lastWifiCheck >= wifiCheckInterval) {
      lastWifiCheck = now;
      Serial.println("[HATA] Wi-Fi baglantisi kesildi! Yeniden baglanma bekleniyor...");
      // ESP32 setAutoReconnect(true) sayesinde arka planda otomatik olarak bağlanmaya çalışacaktır.
    }
    return; // Wi-Fi bağlı değilse MQTT kontrolüne geçme, fonksiyondan çık
  }

  // 2. MQTT Bağlantı Kontrolü
  if (!client.connected()) {
    if (now - lastMqttReconnectAttempt >= mqttReconnectInterval) {
      lastMqttReconnectAttempt = now;
      
      // Yeniden bağlanmayı dene (non-blocking)
      if (reconnectMqtt()) {
        lastMqttReconnectAttempt = 0; // Bağlantı başarılıysa zamanlayıcıyı sıfırla
      }
    }
  }
}
