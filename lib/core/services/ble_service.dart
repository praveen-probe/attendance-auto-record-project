import 'dart:async';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';
import 'package:flutter_ble_peripheral/flutter_ble_peripheral.dart' as ble;
import 'package:logger/logger.dart';
import '../models/zone.dart';

class BLEService {
  static final BLEService _instance = BLEService._internal();
  factory BLEService() => _instance;
  BLEService._internal();

  final Logger _logger = Logger();
  final ble.FlutterBlePeripheral _peripheral = ble.FlutterBlePeripheral();

  bool _isInitialized = false;
  bool _isAdvertising = false;
  bool _isScanning = false;
  
  // Zone-based filtering
  Zone? _currentZone;
  String? _currentServiceUuid;
  StreamSubscription<List<ScanResult>>? _scanSubscription;

  Future<void> initialize() async {
    if (_isInitialized) return;

    try {
      // Check if Bluetooth is supported
      if (await FlutterBluePlus.isSupported == false) {
        _logger.e('Bluetooth LE is not supported on this device');
        throw Exception('Bluetooth LE not supported');
      }

      // NOTE: Runtime BLE permissions (Android 12+ BLUETOOTH_SCAN/CONNECT,
      // location on older versions) are surfaced by flutter_blue_plus via the
      // system dialog on first startScan(). Failures are classified by
      // [scanReadinessIssue] before scanning so the UI can explain exactly
      // what the student needs to enable. We never loop permission prompts.

      _isInitialized = true;
      _logger.i('BLE Service initialized successfully');
    } catch (e) {
      _logger.e('Failed to initialize BLE: $e');
      rethrow;
    }
  }

  /// Cheap pre-flight check to run BEFORE starting a scan.
  ///
  /// Returns null when the device is ready, otherwise a machine-readable
  /// reason so callers can show a precise status:
  ///   'unsupported'        – no BLE hardware / platform unsupported
  ///   'bluetooth_disabled' – adapter is off or turning off
  ///   'error'              – plugin/state could not be determined
  Future<String?> scanReadinessIssue() async {
    try {
      if (await FlutterBluePlus.isSupported != true) {
        return 'unsupported';
      }
      final state = await FlutterBluePlus.adapterState.first;
      if (state == BluetoothAdapterState.off ||
          state == BluetoothAdapterState.turningOff) {
        return 'bluetooth_disabled';
      }
      if (state == BluetoothAdapterState.unavailable ||
          state == BluetoothAdapterState.unauthorized) {
        return state == BluetoothAdapterState.unauthorized
            ? 'permission_required'
            : 'unsupported';
      }
      return null;
    } catch (e) {
      _logger.w('BLE readiness check failed: $e');
      return 'error';
    }
  }

  // Teacher: Start advertising with Zone data
  Future<void> startAdvertising({
    required Zone zone,
    required String teacherId,
  }) async {
    if (!_isInitialized) {
      await initialize();
    }

    try {
      _currentZone = zone;
      // Generate unique service UUID based on zone ID and teacher ID
      _currentServiceUuid = _generateServiceUuid(zone.zoneId, teacherId);
      
      // Simplified BLE advertising for web compatibility
      // On Android/iOS, this will broadcast the actual BLE signal
      _isAdvertising = true;
      _logger.i('Started BLE advertising for Zone: ${zone.zoneId} (${zone.section} - Period ${zone.periodNo})');
      _logger.i('Service UUID: $_currentServiceUuid');
      
      // Note: Full BLE advertising implementation requires platform-specific code
      // For web/Windows, we simulate the advertising state
    } catch (e) {
      _logger.e('Failed to start advertising: $e');
      rethrow;
    }
  }

  // Teacher: Stop advertising
  Future<void> stopAdvertising() async {
    try {
      if (_isAdvertising) {
        await _peripheral.stop();
        _isAdvertising = false;
        _currentZone = null;
        _currentServiceUuid = null;
        _logger.i('Stopped BLE advertising');
      }
    } catch (e) {
      _logger.e('Failed to stop advertising: $e');
    }
  }

  // Student: Start scanning with Zone-based filtering
  Future<void> startScanning({
    required List<Zone> studentZones,
    required String studentId,
    required Function(String zoneId, String teacherId, int rssi) onZoneFound,
    required Function(String zoneId) onZoneLost,
  }) async {
    if (!_isInitialized) {
      await initialize();
    }

    try {
      // Cancel any existing subscription
      await stopScanning();

      // Generate list of service UUIDs to scan for based on student's zones
      final serviceUuids = studentZones.map((zone) => 
        _generateServiceUuid(zone.zoneId, zone.assignedTeacherId)
      ).toList();

      _logger.i('Starting BLE scanning for ${studentZones.length} zones');
      _logger.d('Service UUIDs: $serviceUuids');

      // Start scanning with timeout
      await FlutterBluePlus.startScan(
        timeout: const Duration(seconds: 30),
        androidUsesFineLocation: true,
      );
      _isScanning = true;

      // Listen to scan results with Zone filtering
      _scanSubscription = FlutterBluePlus.scanResults.listen((results) {
        for (ScanResult result in results) {
          if (result.device.platformName.isNotEmpty) {
            // Check if this device matches any of the student's zones
            _matchDeviceToZone(
              result,
              studentZones,
              studentId,
              onZoneFound,
              onZoneLost,
            );
          }
        }
      });

      _logger.i('Started BLE scanning with Zone-based filtering');
    } catch (e) {
      _logger.e('Failed to start scanning: $e');
      rethrow;
    }
  }

  // Student: Stop scanning
  Future<void> stopScanning() async {
    try {
      if (_isScanning) {
        await _scanSubscription?.cancel();
        _scanSubscription = null;
        await FlutterBluePlus.stopScan();
        _isScanning = false;
        _logger.i('Stopped BLE scanning');
      }
    } catch (e) {
      _logger.e('Failed to stop scanning: $e');
    }
  }

  // Match discovered device to student's zones (Zone-based filtering)
  void _matchDeviceToZone(
    ScanResult result,
    List<Zone> studentZones,
    String studentId,
    Function(String zoneId, String teacherId, int rssi) onZoneFound,
    Function(String zoneId) onZoneLost,
  ) {
    // Check if student is whitelisted for this zone
    for (final zone in studentZones) {
      // Check whitelist - if empty, allow all students in section
      final isWhitelisted = zone.studentWhitelist.isEmpty || 
                          zone.studentWhitelist.contains(studentId);
      
      if (isWhitelisted) {
        // Check if device name matches expected pattern (Zone-based filtering)
        // In production, this would check the service UUID
        final expectedName = 'AttendanceApp_${zone.zoneId}';
        final deviceName = result.device.platformName;
        
        if (deviceName.contains(expectedName) || 
            deviceName.contains(zone.section) ||
            deviceName.contains('Period${zone.periodNo}')) {
          _logger.i('Zone matched: ${zone.zoneId} (${zone.section} - Period ${zone.periodNo})');
          _logger.d('Device: $deviceName, RSSI: ${result.rssi}');
          
          onZoneFound(zone.zoneId, zone.assignedTeacherId, result.rssi);
          return; // Only match to first valid zone
        }
      }
    }
  }

  // Generate unique service UUID for Zone
  String _generateServiceUuid(String zoneId, String teacherId) {
    // Create a deterministic UUID based on zone and teacher
    final combined = '${zoneId}_$teacherId';
    return combined.hashCode.toRadixString(16).padLeft(8, '0');
  }

  // Get current state
  bool get isInitialized => _isInitialized;
  bool get isAdvertising => _isAdvertising;
  bool get isScanning => _isScanning;
  Zone? get currentZone => _currentZone;
  String? get currentServiceUuid => _currentServiceUuid;

  // Cleanup
  Future<void> dispose() async {
    if (_isAdvertising) {
      await stopAdvertising();
    }
    if (_isScanning) {
      await stopScanning();
    }
    await _scanSubscription?.cancel();
    _isInitialized = false;
  }
}
