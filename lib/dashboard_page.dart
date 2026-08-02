import 'package:flutter/material.dart';
import 'theme/app_colors.dart';
import 'widgets/pulsing_led.dart';
import 'widgets/water_level_card.dart';
import 'widgets/valve_control_card.dart';
import 'widgets/smart_insights_card.dart';

/// Presentational dashboard shell.
///
/// HOW TO INTEGRATE INTO YOUR EXISTING APP:
/// Do not use this as a new page unless you want to. Instead, take the
/// `body:` contents below and drop them into your existing StatefulWidget's
/// build() method, replacing the constructor parameters here with your
/// real state variables (`currentWaterLevel`, `isValveOpen`,
/// `smartSuggestionText`) and your real MQTT toggle function. Nothing in
/// this file touches MQTT or the Weather API — it only renders UI from
/// values passed in.
class SmartTroughDashboard extends StatelessWidget {
  final int currentWaterLevel;
  final bool isValveOpen;
  final String smartSuggestionText;
  final VoidCallback onToggleValve;
  final bool isSystemOnline;

  const SmartTroughDashboard({
    super.key,
    required this.currentWaterLevel,
    required this.isValveOpen,
    required this.smartSuggestionText,
    required this.onToggleValve,
    this.isSystemOnline = true,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        titleSpacing: 20,
        title: const Text(
          'Smart Trough Control',
          style: TextStyle(
            color: AppColors.textPrimary,
            fontSize: 19,
            fontWeight: FontWeight.w800,
          ),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 20),
            child: Center(
              child: PulsingStatusLed(isOnline: isSystemOnline),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
          children: [
            // A. Primary focal point — liquid wave water level indicator
            WaterLevelCard(currentWaterLevel: currentWaterLevel),
            const SizedBox(height: 16),

            // B. Manual valve control with pulsing glow when active
            ValveControlCard(
              isValveOpen: isValveOpen,
              onToggle: onToggleValve,
            ),
            const SizedBox(height: 16),

            // C. Expandable smart suggestions / weather insights
            SmartInsightsCard(smartSuggestionText: smartSuggestionText),
          ],
        ),
      ),
    );
  }
}

/// ---------------------------------------------------------------------
/// EXAMPLE WIRING (for reference only — remove once integrated).
/// Shows how this would sit inside your existing State class where
/// currentWaterLevel / isValveOpen / smartSuggestionText already exist
/// and are updated by your MQTT / Weather API logic.
/// ---------------------------------------------------------------------
///
/// class YourExistingTroughPageState extends State<YourExistingTroughPage> {
///   int currentWaterLevel = 0;          // <- already updated by MQTT
///   bool isValveOpen = false;           // <- already updated by MQTT
///   String smartSuggestionText = '';    // <- already updated by Weather API
///
///   void _handleValveToggle() {
///     // Your existing MQTT publish / backend call stays exactly as is:
///     // mqttClient.publish('trough/valve', isValveOpen ? 'CLOSE' : 'OPEN');
///     setState(() {
///       isValveOpen = !isValveOpen;
///     });
///   }
///
///   @override
///   Widget build(BuildContext context) {
///     return SmartTroughDashboard(
///       currentWaterLevel: currentWaterLevel,
///       isValveOpen: isValveOpen,
///       smartSuggestionText: smartSuggestionText,
///       onToggleValve: _handleValveToggle,
///     );
///   }
/// }
