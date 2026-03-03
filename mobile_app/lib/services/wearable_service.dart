import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';
import 'package:watch_connectivity_garmin/watch_connectivity_garmin.dart';

/// Bridge service for Bluetooth wearable devices.
/// Supports Standard BLE Heart Rate profiles (Polar, COROS) and 
/// Garmin Connect IQ watches via a proprietary background bridge.
class WearableService {
  final _garmin = WatchConnectivityGarmin();
  
  /// Checks if the current platform supports Garmin communication (Android/iOS only).
  bool get isGarminSupported => !kIsWeb && (Platform.isAndroid || Platform.isIOS);

  // Universal UUIDs for standard Heart Rate Profile (HRP)
  final Guid hrServiceUuid = Guid("180D");
  final Guid hrCharUuid = Guid("2A37");

  // Callbacks
  Function(String deviceId, int bpm)? onHeartRateReceived;
  Function(String deviceId, Map<String, dynamic> data)? onGarminDataReceived;

  WearableService({this.onHeartRateReceived, this.onGarminDataReceived});

  /// Initializes the Garmin Connect IQ SDK.
  /// Requires a valid applicationId matching the Garmin Watch App manifest.
  void initializeGarmin(String garminAppId) {
    if (!isGarminSupported) return;

    _garmin.initialize(GarminInitializationOptions(
      applicationId: garminAppId,
      urlScheme: 'swimlogger',
    ));

    _garmin.messageStream.listen((message) {
      if (onGarminDataReceived != null) {
        onGarminDataReceived!('GARMIN-WATCH', message);
      }
    });
  }

  // --- Universal BLE Heart Rate (Polar, COROS, etc.) ---

  StreamSubscription? _scanSubscription;

  /// Starts a scan and identifies devices by brand
  void startScanning({bool isWatchOnly = false}) {
    // Broaden scan: Remove service filter because many watches (Mi Band)
    // do not broadcast the HR service until paired or configured.
    FlutterBluePlus.startScan(
      timeout: const Duration(seconds: 15)
    );
    
    _scanSubscription = FlutterBluePlus.scanResults.listen((results) {
      for (ScanResult r in results) {
        final name = (r.device.platformName.isNotEmpty ? r.device.platformName : r.advertisementData.advName).toLowerCase();
        if (name.isEmpty) continue;

        // Identify brands
        bool isXiaomi = name.contains('mi band') || name.contains('xiaomi') || name.contains('miband');
        bool isAmazfit = name.contains('amazfit') || name.contains('zepp');
        bool hasHR = r.advertisementData.serviceUuids.contains(hrServiceUuid);
        
        if (hasHR || isXiaomi || isAmazfit) {
          // If we find a match, attempt to connect and discover services
          connectToHRDevice(r.device);
        }
      }
    });
  }

  /// Establishes a connection to a heart rate strap and subscribes to its notification stream.
  Future<void> connectToHRDevice(BluetoothDevice device) async {
    await device.connect();
    List<BluetoothService> services = await device.discoverServices();
    
    for (var service in services) {
      if (service.uuid == hrServiceUuid) {
        for (var char in service.characteristics) {
          if (char.uuid == hrCharUuid) {
            await char.setNotifyValue(true);
            // Use lastValueStream for modern flutter_blue_plus support
            char.lastValueStream.listen((value) {
              if (value.isNotEmpty && onHeartRateReceived != null) {
                // Standard BLE HR format: 1st byte flags, 2nd byte BPM
                int bpm = value[1]; 
                onHeartRateReceived!(device.remoteId.str, bpm);
              }
            });
          }
        }
      }
    }
  }

  // --- Garmin Remote Control ---

  /// Sends a command (e.g. START/STOP) to the Garmin Watch app.
  void sendToGarmin(Map<String, dynamic> msg) {
    if (isGarminSupported) {
      _garmin.sendMessage(msg);
    }
  }

  void dispose() {
    _scanSubscription?.cancel();
  }
}
