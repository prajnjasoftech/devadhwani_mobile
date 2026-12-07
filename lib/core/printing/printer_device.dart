import 'package:flutter_blue_plus/flutter_blue_plus.dart';

/// Represents a Bluetooth thermal printer device
class PrinterDevice {
  final String id;
  final String name;
  final BluetoothDevice? bluetoothDevice;
  final bool isConnected;

  const PrinterDevice({
    required this.id,
    required this.name,
    this.bluetoothDevice,
    this.isConnected = false,
  });

  PrinterDevice copyWith({
    String? id,
    String? name,
    BluetoothDevice? bluetoothDevice,
    bool? isConnected,
  }) {
    return PrinterDevice(
      id: id ?? this.id,
      name: name ?? this.name,
      bluetoothDevice: bluetoothDevice ?? this.bluetoothDevice,
      isConnected: isConnected ?? this.isConnected,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is PrinterDevice && other.id == id;
  }

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() => 'PrinterDevice(id: $id, name: $name, connected: $isConnected)';
}

/// Printer connection state
enum PrinterConnectionState {
  disconnected,
  connecting,
  connected,
  error,
}

/// Print job status
enum PrintJobStatus {
  pending,
  printing,
  completed,
  failed,
}

/// Represents a print job
class PrintJob {
  final String id;
  final String title;
  final List<int> data;
  final DateTime createdAt;
  final PrintJobStatus status;
  final String? errorMessage;

  const PrintJob({
    required this.id,
    required this.title,
    required this.data,
    required this.createdAt,
    this.status = PrintJobStatus.pending,
    this.errorMessage,
  });

  PrintJob copyWith({
    String? id,
    String? title,
    List<int>? data,
    DateTime? createdAt,
    PrintJobStatus? status,
    String? errorMessage,
  }) {
    return PrintJob(
      id: id ?? this.id,
      title: title ?? this.title,
      data: data ?? this.data,
      createdAt: createdAt ?? this.createdAt,
      status: status ?? this.status,
      errorMessage: errorMessage ?? this.errorMessage,
    );
  }
}
