/// ─────────────────────────────────────────────
///  Constants — all hardcoded values in one place.
///  When connecting to real hardware, update the
///  TODO sections below.
/// ─────────────────────────────────────────────
class AppConstants {
  AppConstants._();

  // ── App ────────────────────────────────────
  static const String appName    = 'Valorian EV';
  static const String teamName   = 'Team Valorian';
  static const String vehicleName = 'ValorianEV_Unit01';

  // ── Splash timing ──────────────────────────
  static const int splashMinSeconds  = 2;
  static const int bleTimeoutSeconds = 10;
  static const int apiTimeoutSeconds = 5;

  // ── BLE ────────────────────────────────────
  /// TODO: Replace with your actual ESP32 BLE service UUID.
  /// Find this in your ESP32 Arduino/IDF BLE server code.
  /// Example: BLEService *pService = pServer->createService("YOUR-UUID-HERE");
  static const String bleServiceUuid = 'TODO_REPLACE_WITH_ESP32_SERVICE_UUID';

  /// TODO: Replace with your ESP32 characteristic UUIDs.
  /// One characteristic for receiving vehicle data (notify),
  /// one for sending commands (write).
  static const String bleDataCharUuid    = 'TODO_REPLACE_WITH_DATA_CHAR_UUID';
  static const String bleCommandCharUuid = 'TODO_REPLACE_WITH_COMMAND_CHAR_UUID';

  /// TODO: Replace with your ESP32 device name as advertised over BLE.
  static const String bleDeviceName = 'ValorianEV';

  // ── API ────────────────────────────────────
  /// TODO: Replace with your actual FastAPI server URL.
  /// During development: use your laptop's IP on the same WiFi
  /// e.g. 'http://192.168.1.10:8000'
  /// Production: your deployed server URL
  static const String apiBaseUrl = 'TODO_REPLACE_WITH_FASTAPI_URL';

  static const String apiVehicleStatus  = '/vehicle/status';
  static const String apiLockCommand    = '/vehicle/lock';
  static const String apiUnlockCommand  = '/vehicle/unlock';
  static const String apiRideHistory    = '/rides';
  static const String apiAlerts         = '/alerts';
  static const String apiGeofenceZones  = '/geofence/zones';

  // ── BLE JSON Keys ──────────────────────────
  /// These must match exactly what the ESP32 sends in its JSON payload.
  /// TODO: Confirm these match your ESP32 firmware JSON output.
  /// Example ESP32 output: {"spd":42,"bat":81,"lat":18.627,"lon":73.799,"lk":false,"tmp":38}
  static const String keySpeed       = 'spd';
  static const String keyBattery     = 'bat';
  static const String keyLatitude    = 'lat';
  static const String keyLongitude   = 'lon';
  static const String keyLocked      = 'lk';
  static const String keyMotorTemp   = 'tmp';
  static const String keyTimestamp   = 'ts';

  // ── BLE Commands ───────────────────────────
  /// TODO: Confirm these command strings match your ESP32 firmware
  /// command parser. ESP32 should read these and act accordingly.
  static const String cmdLock        = 'LOCK';
  static const String cmdUnlock      = 'UNLOCK';
  static const String cmdImmobilize  = 'IMMOB_ON';
  static const String cmdDeimmobilize = 'IMMOB_OFF';
  static const String cmdSpeedLimit  = 'SPD_LIM:'; // append value e.g. 'SPD_LIM:25'

  // ── Geofence ───────────────────────────────
  static const double geofenceCheckIntervalSeconds = 5.0;
  static const double minMovementMeters = 2.0; // min GPS delta to add route point

  // ── Stale data threshold ───────────────────
  static const int staleDataSeconds = 5; // data older than this = stale

  // ── Firebase ───────────────────────────────
  /// TODO: Add your google-services.json (Android) and
  /// GoogleService-Info.plist (iOS) from Firebase Console
  /// to android/app/ and ios/Runner/ respectively.

  // ── Anthropic API (ARIA Chatbot) ───────────
  /// TODO: Replace with your Anthropic API key from console.anthropic.com
  /// ⚠️ For production: proxy through FastAPI so key is never in the app.
  /// Leave as 'TODO...' to use demo mode (scripted offline responses).
  static const String anthropicApiKey = String.fromEnvironment('ANTHROPIC_API_KEY');

}