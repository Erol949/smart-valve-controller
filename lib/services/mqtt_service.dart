import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:mqtt_client/mqtt_client.dart';
import 'package:mqtt_client/mqtt_server_client.dart';

/// Connection states for the MQTT Client
enum MqttConnectionStatus {
  disconnected,
  connecting,
  connected,
  connectionFailed,
}

class MqttService {
  final String serverUri;
  final String clientId;
  final int port;
  
  MqttServerClient? _client;
  MqttConnectionStatus _connectionStatus = MqttConnectionStatus.disconnected;

  // Callbacks to communicate with Provider
  Function(MqttConnectionStatus)? onStatusChanged;
  Function(String topic, String message)? onMessageReceived;

  MqttService({
    this.serverUri = 'ec994a8e7909424f9f2b994e0a2f6e59.s1.eu.hivemq.cloud', 
    this.clientId = 'flutter_valve_controller_client',
    this.port = 8883, 
  });

  MqttConnectionStatus get connectionStatus => _connectionStatus;

  /// Initializes and attempts to connect to the MQTT Broker
  Future<bool> connect() async {
    _updateStatus(MqttConnectionStatus.connecting);
    
    // We append a random suffix to client ID to prevent collisions on the broker
    final uniqueClientId = '${clientId}_${DateTime.now().millisecondsSinceEpoch}';
    _client = MqttServerClient.withPort(serverUri, uniqueClientId, port);
    
    // GÜNCEL VE DOĞRU GÜVENLİK AYARLARI BURADA
    _client!.setProtocolV311(); // Yeni nesil MQTT dili (BU KESİNLİKLE KALSIN)
    _client!.secure = true; 
    _client!.onBadCertificate = (dynamic cert) => true; 
    // (useWebSocket satırı artık yok!)

    // Connection configuration
    _client!.logging(on: true);
    _client!.keepAlivePeriod = 20;
    _client!.port = port;
    _client!.autoReconnect = true;
    _client!.resubscribeOnAutoReconnect = true;

    // Callbacks
    _client!.onConnected = _onConnected;
    _client!.onDisconnected = _onDisconnected;
    _client!.onSubscribed = _onSubscribed;
    _client!.pongCallback = _onPong;

    final connMessage = MqttConnectMessage()
        .withClientIdentifier(uniqueClientId)
        .authenticateAs('telemetri', '5AEGJVULd.Kigfy')
        .startClean(); 
    
    // .withWillQos(MqttQos.atLeastOnce) SATIRINI TAMAMEN SİLDİK!
    
    _client!.connectionMessage = connMessage;

    try {
      debugPrint('MQTT: Connecting to $serverUri:$port ...');
      await _client!.connect();
    } on NoConnectionException catch (e) {
      debugPrint('MQTT: Connection failed - $e');
      _client!.disconnect();
      _updateStatus(MqttConnectionStatus.connectionFailed);
      return false;
    } on SocketException catch (e) {
      debugPrint('MQTT: Socket exception - $e');
      _client!.disconnect();
      _updateStatus(MqttConnectionStatus.connectionFailed);
      return false;
    } catch (e) {
      debugPrint('MQTT: Unknown exception during connect - $e');
      _client!.disconnect();
      _updateStatus(MqttConnectionStatus.connectionFailed);
      return false;
    }

    if (_client!.connectionStatus!.state == MqttConnectionState.connected) {
      _updateStatus(MqttConnectionStatus.connected);
      debugPrint('MQTT: Connection successful!');
      
      // Setup incoming message listener
      _client!.updates!.listen(_onMessageStream);
      return true;
    } else {
      debugPrint('MQTT: Connection attempt completed but status is: ${_client!.connectionStatus!.state}');
      _client!.disconnect();
      _updateStatus(MqttConnectionStatus.connectionFailed);
      return false;
    }
  }

  /// Disconnects from the broker
  void disconnect() {
    debugPrint('MQTT: Disconnecting from broker...');
    _client?.disconnect();
    _updateStatus(MqttConnectionStatus.disconnected);
  }

  /// Subscribes to a specified topic
  void subscribe(String topic) {
    if (_client != null && _client!.connectionStatus!.state == MqttConnectionState.connected) {
      debugPrint('MQTT: Subscribing to $topic');
      _client!.subscribe(topic, MqttQos.atMostOnce);
    } else {
      debugPrint('MQTT: Cannot subscribe. Client not connected.');
    }
  }

  /// Unsubscribes from a specified topic
  void unsubscribe(String topic) {
    if (_client != null && _client!.connectionStatus!.state == MqttConnectionState.connected) {
      debugPrint('MQTT: Unsubscribing from $topic');
      _client!.unsubscribe(topic);
    }
  }

  /// Publishes a message to a topic
  void publish(String topic, String message, {bool retain = false}) {
    if (_client != null && _client!.connectionStatus!.state == MqttConnectionState.connected) {
      final builder = MqttClientPayloadBuilder();
      builder.addString(message);
      
      debugPrint('MQTT: Publishing "$message" to topic "$topic" (retain: $retain)');
      _client!.publishMessage(topic, MqttQos.atMostOnce, builder.payload!, retain: retain);
    } else {
      debugPrint('MQTT: Cannot publish. Client not connected.');
    }
  }

  /// Updates status and triggers callback
  void _updateStatus(MqttConnectionStatus status) {
    _connectionStatus = status;
    if (onStatusChanged != null) {
      onStatusChanged!(status);
    }
  }

  // --- Callbacks ---

  void _onConnected() {
    debugPrint('MQTT Callback: Connected');
    _updateStatus(MqttConnectionStatus.connected);
  }

  void _onDisconnected() {
    debugPrint('MQTT Callback: Disconnected');
    _updateStatus(MqttConnectionStatus.disconnected);
  }

  void _onSubscribed(String topic) {
    debugPrint('MQTT Callback: Subscribed to topic $topic');
  }

  void _onPong() {
    debugPrint('MQTT Callback: Ping response (Pong) received');
  }

  /// Handles incoming messages from the subscription stream
  void _onMessageStream(List<MqttReceivedMessage<MqttMessage>> c) {
    final recMessage = c[0].payload as MqttPublishMessage;
    final payload = MqttPublishPayload.bytesToStringAsString(recMessage.payload.message);
    final topic = c[0].topic;

    debugPrint('MQTT: Received message "$payload" from topic "$topic"');
    
    if (onMessageReceived != null) {
      onMessageReceived!(topic, payload);
    }
  }
}