import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'providers/valve_provider.dart';
import 'screens/home_screen.dart';
import 'services/mqtt_service.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  
  // Argümanları tamamen temizledik. 
  // Artık mqtt_service.dart içindeki HiveMQ adresini ve güvenli şifreleri otomatik çekecek.
  final mqttService = MqttService();

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider<ValveProvider>(
          create: (_) => ValveProvider(mqttService: mqttService),
        ),
      ],
      child: const MyApp(),
    ),
  );
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Bahçe Vanası Kontrolü',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        primarySwatch: Colors.teal,
        colorScheme: ColorScheme.fromSeed(
          seedColor: Colors.teal,
          primary: Colors.teal[700],
          secondary: Colors.tealAccent[400],
        ),
      ),
      home: const HomeScreen(),
    );
  }
}