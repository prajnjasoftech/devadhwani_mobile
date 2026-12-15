import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'printer_device.dart';

/// Service for managing Bluetooth thermal printer connections
class PrinterService {
  static const String _lastPrinterKey = 'last_connected_printer_id';
  static const String _printerServiceUuid = '49535343-fe7d-4ae5-8fa9-9fafd205e455';
  static const String _printerCharacteristicUuid = '49535343-8841-43f4-a8d4-ecbe34729bb3';

  // Connection state
  final _connectionStateController = StreamController<PrinterConnectionState>.broadcast();
  Stream<PrinterConnectionState> get connectionState => _connectionStateController.stream;

  // Connected device
  final _connectedDeviceController = StreamController<PrinterDevice?>.broadcast();
  Stream<PrinterDevice?> get connectedDevice => _connectedDeviceController.stream;

  // Available devices
  final _devicesController = StreamController<List<PrinterDevice>>.broadcast();
  Stream<List<PrinterDevice>> get devices => _devicesController.stream;

  // Current state
  PrinterDevice? _currentDevice;
  BluetoothCharacteristic? _writeCharacteristic;
  final List<PrinterDevice> _foundDevices = [];
  bool _isScanning = false;
  StreamSubscription? _connectionSubscription;

  PrinterService();

  /// Check and request Bluetooth permissions
  Future<bool> requestPermissions() async {
    if (defaultTargetPlatform == TargetPlatform.android) {
      final bluetoothScan = await Permission.bluetoothScan.request();
      final bluetoothConnect = await Permission.bluetoothConnect.request();
      final location = await Permission.location.request();

      return bluetoothScan.isGranted &&
          bluetoothConnect.isGranted &&
          location.isGranted;
    }
    return true;
  }

  /// Check if Bluetooth is available and on
  Future<bool> isBluetoothAvailable() async {
    try {
      final adapterState = await FlutterBluePlus.adapterState.first;
      return adapterState == BluetoothAdapterState.on;
    } catch (e) {
      debugPrint('Error checking Bluetooth: $e');
      return false;
    }
  }

  /// Start scanning for Bluetooth devices
  Future<void> startScan({Duration timeout = const Duration(seconds: 10)}) async {
    if (_isScanning) return;

    final hasPermission = await requestPermissions();
    if (!hasPermission) {
      debugPrint('Bluetooth permissions not granted');
      return;
    }

    final isAvailable = await isBluetoothAvailable();
    if (!isAvailable) {
      debugPrint('Bluetooth is not available or turned off');
      return;
    }

    _isScanning = true;
    _foundDevices.clear();
    _devicesController.add([]);

    try {
      // Listen for scan results
      FlutterBluePlus.scanResults.listen((results) {
        for (final result in results) {
          final device = result.device;
          final name = device.platformName.isNotEmpty
              ? device.platformName
              : 'Unknown Device';

          // Filter for likely printers (usually have "Printer" in name or specific service UUIDs)
          if (_isPrinterDevice(result)) {
            final printerDevice = PrinterDevice(
              id: device.remoteId.str,
              name: name,
              bluetoothDevice: device,
              isConnected: false,
            );

            if (!_foundDevices.contains(printerDevice)) {
              _foundDevices.add(printerDevice);
              _devicesController.add(List.from(_foundDevices));
            }
          }
        }
      });

      // Start scan
      await FlutterBluePlus.startScan(timeout: timeout);
    } catch (e) {
      debugPrint('Error scanning: $e');
    } finally {
      _isScanning = false;
    }
  }

  /// Stop scanning
  Future<void> stopScan() async {
    if (_isScanning) {
      await FlutterBluePlus.stopScan();
      _isScanning = false;
    }
  }

  /// Check if device is likely a printer
  bool _isPrinterDevice(ScanResult result) {
    final name = result.device.platformName.toLowerCase();

    // Common printer name patterns
    final printerKeywords = [
      'printer',
      'print',
      'pos',
      'thermal',
      'receipt',
      'esc',
      'bluetooth printer',
      'bt-',
      'mtp-',
      'spp',
    ];

    for (final keyword in printerKeywords) {
      if (name.contains(keyword)) {
        return true;
      }
    }

    // Also include devices with good signal that could be printers
    // Most thermal printers don't advertise specific names
    return result.rssi > -70 && name.isNotEmpty;
  }

  /// Connect to a printer
  Future<bool> connect(PrinterDevice device) async {
    if (device.bluetoothDevice == null) return false;

    _connectionStateController.add(PrinterConnectionState.connecting);

    try {
      final btDevice = device.bluetoothDevice!;

      // Disconnect from any current device
      await disconnect();

      // Connect to device
      await btDevice.connect(timeout: const Duration(seconds: 15));

      // Listen for disconnection
      _connectionSubscription = btDevice.connectionState.listen((state) {
        if (state == BluetoothConnectionState.disconnected) {
          _handleDisconnection();
        }
      });

      // Discover services
      final services = await btDevice.discoverServices();

      debugPrint('Found ${services.length} services');

      // Known printer service UUIDs (common for thermal printers)
      final printerServiceUuids = [
        '49535343-fe7d-4ae5-8fa9-9fafd205e455', // Common SPP-like service
        '0000ff00-0000-1000-8000-00805f9b34fb', // Generic printer service
        '0000ffe0-0000-1000-8000-00805f9b34fb', // HM-10/BLE module
        '00001101-0000-1000-8000-00805f9b34fb', // SPP (Serial Port Profile)
        'e7810a71-73ae-499d-8c15-faa9aef0c3f2', // Nordic UART
      ];

      // First try to find characteristic in known printer services
      for (final service in services) {
        final serviceUuid = service.uuid.toString().toLowerCase();
        debugPrint('Service: $serviceUuid');

        for (final printerUuid in printerServiceUuids) {
          if (serviceUuid.contains(printerUuid.toLowerCase())) {
            for (final char in service.characteristics) {
              if (char.properties.write || char.properties.writeWithoutResponse) {
                _writeCharacteristic = char;
                debugPrint('Found printer characteristic in known service: ${char.uuid}');
                break;
              }
            }
            if (_writeCharacteristic != null) break;
          }
        }
        if (_writeCharacteristic != null) break;
      }

      // Fallback: find any writable characteristic
      if (_writeCharacteristic == null) {
        for (final service in services) {
          for (final char in service.characteristics) {
            if (char.properties.write || char.properties.writeWithoutResponse) {
              _writeCharacteristic = char;
              debugPrint('Using fallback characteristic: ${char.uuid}');
              break;
            }
          }
          if (_writeCharacteristic != null) break;
        }
      }

      if (_writeCharacteristic == null) {
        debugPrint('No write characteristic found');
        await btDevice.disconnect();
        _connectionStateController.add(PrinterConnectionState.error);
        return false;
      }

      // Save as last connected printer
      await _saveLastPrinter(device.id);

      _currentDevice = device.copyWith(isConnected: true);
      _connectedDeviceController.add(_currentDevice);
      _connectionStateController.add(PrinterConnectionState.connected);

      debugPrint('Connected to printer: ${device.name}');
      return true;
    } catch (e) {
      debugPrint('Error connecting to printer: $e');
      _connectionStateController.add(PrinterConnectionState.error);
      return false;
    }
  }

  /// Disconnect from current printer
  Future<void> disconnect() async {
    _connectionSubscription?.cancel();
    _connectionSubscription = null;

    if (_currentDevice?.bluetoothDevice != null) {
      try {
        await _currentDevice!.bluetoothDevice!.disconnect();
      } catch (e) {
        debugPrint('Error disconnecting: $e');
      }
    }

    _writeCharacteristic = null;
    _currentDevice = null;
    _connectedDeviceController.add(null);
    _connectionStateController.add(PrinterConnectionState.disconnected);
  }

  void _handleDisconnection() {
    _writeCharacteristic = null;
    _currentDevice = null;
    _connectedDeviceController.add(null);
    _connectionStateController.add(PrinterConnectionState.disconnected);
  }

  /// Print raw bytes
  Future<bool> printBytes(List<int> bytes) async {
    if (_writeCharacteristic == null || _currentDevice == null) {
      debugPrint('Printer not connected');
      return false;
    }

    try {
      // Request higher MTU for better throughput
      if (_currentDevice?.bluetoothDevice != null) {
        try {
          await _currentDevice!.bluetoothDevice!.requestMtu(512);
        } catch (e) {
          debugPrint('MTU request failed (non-critical): $e');
        }
      }

      // Use smaller chunks for better compatibility with thermal printers
      // Many thermal printers have small buffers (20-100 bytes)
      const chunkSize = 100;
      final useWithoutResponse = _writeCharacteristic!.properties.writeWithoutResponse;

      debugPrint('Printing ${bytes.length} bytes in chunks of $chunkSize (withoutResponse: $useWithoutResponse)');

      for (var i = 0; i < bytes.length; i += chunkSize) {
        final end = (i + chunkSize < bytes.length) ? i + chunkSize : bytes.length;
        final chunk = bytes.sublist(i, end);

        await _writeCharacteristic!.write(
          Uint8List.fromList(chunk),
          withoutResponse: useWithoutResponse,
        );

        // Longer delay between chunks for printer buffer processing
        await Future.delayed(const Duration(milliseconds: 100));
      }

      debugPrint('Print completed successfully');
      return true;
    } catch (e) {
      debugPrint('Error printing: $e');
      return false;
    }
  }

  /// Try to auto-connect to last used printer
  Future<bool> autoConnect() async {
    final lastPrinterId = await _getLastPrinter();
    if (lastPrinterId == null) return false;

    // Scan for devices
    await startScan(timeout: const Duration(seconds: 5));
    await Future.delayed(const Duration(seconds: 5));
    await stopScan();

    // Find last printer in discovered devices
    final lastPrinter = _foundDevices.where((d) => d.id == lastPrinterId).firstOrNull;
    if (lastPrinter != null) {
      return await connect(lastPrinter);
    }

    return false;
  }

  Future<void> _saveLastPrinter(String printerId) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_lastPrinterKey, printerId);
  }

  Future<String?> _getLastPrinter() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_lastPrinterKey);
  }

  /// Check if connected
  bool get isConnected => _currentDevice != null && _writeCharacteristic != null;

  /// Get current device
  PrinterDevice? get currentDevice => _currentDevice;

  /// Dispose resources
  void dispose() {
    _connectionSubscription?.cancel();
    _connectionStateController.close();
    _connectedDeviceController.close();
    _devicesController.close();
  }
}
