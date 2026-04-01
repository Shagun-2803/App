import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import '../models/chat_message.dart';
import '../models/vehicle_data.dart';
import '../models/alert.dart';
import '../core/constants.dart';  // ← this line must exist

/// ─────────────────────────────────────────────
///  ChatProvider — manages the AI chatbot.
///
///  Every message sent includes a system prompt
///  that injects the current vehicle telemetry,
///  so the assistant always knows the live state
///  of your EV.
///
///  TODO CHECKLIST:
///  1. Add your Anthropic API key in constants.dart
///     (AppConstants.anthropicApiKey)
///  2. In production: move API key to your FastAPI
///     backend and proxy requests through it so
///     the key is never in the app binary.
///     FastAPI endpoint: POST /chat
///     → forwards to Anthropic with server key
/// ─────────────────────────────────────────────
class ChatProvider extends ChangeNotifier {
  final List<ChatMessage> _messages = [];
  bool _isTyping = false;
  String? _error;

  List<ChatMessage> get messages  => List.unmodifiable(_messages);
  bool              get isTyping  => _isTyping;
  String?           get error     => _error;

  // Keep last N messages in context (to avoid huge API calls)
  static const int _maxContextMessages = 20;

  /// Send a message. Injects vehicle data + alert context automatically.
  Future<void> sendMessage({
    required String text,
    VehicleData? vehicleData,
    ConnectionStatus? connectionStatus,
    List<VehicleAlert> recentAlerts = const [],
  }) async {
    if (text.trim().isEmpty) return;

    // Add user message
    final userMsg = ChatMessage(
      id:        DateTime.now().millisecondsSinceEpoch.toString(),
      content:   text.trim(),
      isUser:    true,
      timestamp: DateTime.now(),
    );
    _messages.add(userMsg);
    _isTyping = true;
    _error    = null;
    notifyListeners();

    // Add loading placeholder for assistant
    final loadingId = '${DateTime.now().millisecondsSinceEpoch}_loading';
    _messages.add(ChatMessage(
      id:        loadingId,
      content:   '',
      isUser:    false,
      timestamp: DateTime.now(),
      isLoading: true,
    ));
    notifyListeners();

    try {
      final reply = await _callAnthropicApi(
        userMessage:      text.trim(),
        vehicleData:      vehicleData,
        connectionStatus: connectionStatus,
        recentAlerts:     recentAlerts,
      );

      // Replace loading message with actual reply
      final idx = _messages.indexWhere((m) => m.id == loadingId);
      if (idx != -1) {
        _messages[idx] = ChatMessage(
          id:        loadingId,
          content:   reply,
          isUser:    false,
          timestamp: DateTime.now(),
        );
      }
    } catch (e) {
      final idx = _messages.indexWhere((m) => m.id == loadingId);
      if (idx != -1) {
        _messages[idx] = ChatMessage(
          id:        loadingId,
          content:   'Sorry, I couldn\'t connect. Check your internet and try again.',
          isUser:    false,
          timestamp: DateTime.now(),
          isError:   true,
        );
      }
      _error = e.toString();
    } finally {
      _isTyping = false;
      notifyListeners();
    }
  }

  Future<String> _callAnthropicApi({
    required String userMessage,
    VehicleData? vehicleData,
    ConnectionStatus? connectionStatus,
    List<VehicleAlert> recentAlerts = const [],
  }) async {
    // Build conversation history for context (last N messages, excluding loading)
    final history = _messages
        .where((m) => !m.isLoading && !m.isError)
        .take(_maxContextMessages)
        .map((m) => m.toApiMessage())
        .toList();

    final response = await http.post(
      Uri.parse('https://api.anthropic.com/v1/messages'),
      headers: {
        'Content-Type': 'application/json',
        'x-api-key': AppConstants.anthropicApiKey,
        'anthropic-version': '2023-06-01',
      },
      body: jsonEncode({
        'model':      'claude-haiku-4-5-20251001', // Fast + cheap for chat
        'max_tokens': 800,
        'system':     _buildSystemPrompt(
          vehicleData:      vehicleData,
          connectionStatus: connectionStatus,
          recentAlerts:     recentAlerts,
        ),
        'messages': history,
      }),
    ).timeout(const Duration(seconds: 30));

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body) as Map<String, dynamic>;
      final content = data['content'] as List<dynamic>;
      return content
          .where((c) => (c as Map)['type'] == 'text')
          .map((c) => (c as Map)['text'] as String)
          .join('');
    } else if (response.statusCode == 401) {
      throw Exception('Invalid API key. Add your Anthropic API key in constants.dart');
    } else {
      throw Exception('API error ${response.statusCode}: ${response.body}');
    }
  }

  /// Builds a dynamic system prompt that includes live vehicle state.
  String _buildSystemPrompt({
    VehicleData? vehicleData,
    ConnectionStatus? connectionStatus,
    List<VehicleAlert> recentAlerts = const [],
  }) {
    // Vehicle state section
    final vehicleSection = vehicleData != null
        ? '''
LIVE VEHICLE DATA (real-time from ESP32):
- Speed: ${vehicleData.speedKmh.toStringAsFixed(1)} km/h
- Battery: ${vehicleData.batteryPercent}%
- Estimated range: ${(vehicleData.batteryPercent * 0.8).toStringAsFixed(0)} km
- Lock status: ${vehicleData.isLocked ? 'LOCKED' : 'UNLOCKED'}
- Motor temperature: ${vehicleData.motorTempCelsius.toStringAsFixed(1)}°C
- GPS: ${vehicleData.gpsPosition != null ? '${vehicleData.gpsPosition!.latitude.toStringAsFixed(4)}, ${vehicleData.gpsPosition!.longitude.toStringAsFixed(4)}' : 'No GPS fix'}
- Last update: ${vehicleData.timestamp.toLocal()}
- Connection: ${_connectionLabel(connectionStatus)}
'''
        : '''
VEHICLE DATA: Currently offline / not connected.
''';

    // Recent alerts section
    final alertSection = recentAlerts.isNotEmpty
        ? '''
RECENT ALERTS (last ${recentAlerts.length}):
${recentAlerts.take(3).map((a) => '- [${a.severity.name.toUpperCase()}] ${a.title}: ${a.description}').join('\n')}
'''
        : 'RECENT ALERTS: None\n';

    return '''
You are ARIA (Autonomous Riding Intelligence Assistant), the smart onboard AI for the Valorian EV — a one-seater smart electric two-wheeler built by Team Valorian at PCCOE (Pimpri Chinchwad College of Engineering), Pune, India.

You have TWO roles:
1. VEHICLE ASSISTANT: Answer questions about the vehicle's current status using the live data below.
2. GENERAL EV EXPERT: Answer questions about electric vehicles, riding tips, battery care, motor maintenance, traffic rules, route planning, and anything EV-related.

$vehicleSection
$alertSection

PERSONALITY:
- Friendly, concise, and confident — like a co-pilot
- Use the vehicle data naturally when relevant (e.g. if asked about range, use the actual battery %)
- Keep answers short unless the user asks for detail
- For critical safety issues (motor overheating, low battery on a long route), proactively warn
- You are talking to Shagun, the app developer and rider

CAPABILITIES YOU CAN HELP WITH:
- "Is my battery enough for X km?" → calculate using actual battery %
- "Is my motor overheating?" → check motor temp
- "What does this alert mean?" → explain alerts in simple terms
- "How do I take care of my EV battery?" → general EV advice
- "Best riding practices for electric scooters" → riding tips
- "How does BLE/ESP32 work?" → technical questions about the system
- Anything else EV/riding/tech related

LIMITATIONS:
- You cannot directly control the vehicle (lock/unlock/immobilize) — direct user to the Control screen
- You cannot access ride history directly — direct user to the History screen
- If you don't know something, be honest

Format responses in plain text. Use short paragraphs. No markdown headers. Bullet points are fine for lists.
''';
  }

  String _connectionLabel(ConnectionStatus? status) {
    if (status == null) return 'Unknown';
    switch (status) {
      case ConnectionStatus.ble:        return 'BLE (direct ESP32)';
      case ConnectionStatus.api:        return 'Remote API';
      case ConnectionStatus.scanning:   return 'Scanning...';
      case ConnectionStatus.connecting: return 'Connecting...';
      case ConnectionStatus.offline:    return 'Offline';
    }
  }

  void clearChat() {
    _messages.clear();
    _error = null;
    notifyListeners();
  }
}

// TODO: Move this to constants.dart
// ignore: avoid_classes_with_only_static_members
class AppConstants {
  /// TODO: Replace with your actual Anthropic API key.
  /// Get one at: https://console.anthropic.com
  ///
  /// ⚠️ IMPORTANT FOR PRODUCTION:
  /// Never ship an API key in a released app.
  /// Instead, create a FastAPI endpoint:
  ///   POST /chat { messages: [...], vehicle_data: {...} }
  /// and call that from Flutter instead of calling
  /// Anthropic directly. The FastAPI server holds the key.
  static const String anthropicApiKey = String.fromEnvironment('ANTHROPIC_API_KEY');
}