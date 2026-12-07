import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get_it/get_it.dart';

import '../../../config/theme/app_theme.dart';
import '../../../core/printing/printing.dart';

class PrinterSettingsPage extends StatefulWidget {
  const PrinterSettingsPage({super.key});

  @override
  State<PrinterSettingsPage> createState() => _PrinterSettingsPageState();
}

class _PrinterSettingsPageState extends State<PrinterSettingsPage> {
  final _printerService = GetIt.instance<PrinterService>();

  bool _isScanning = false;
  bool _isConnecting = false;
  List<PrinterDevice> _devices = [];
  PrinterDevice? _connectedDevice;
  PrinterConnectionState _connectionState = PrinterConnectionState.disconnected;

  StreamSubscription? _devicesSubscription;
  StreamSubscription? _connectionSubscription;
  StreamSubscription? _deviceSubscription;

  @override
  void initState() {
    super.initState();
    _setupListeners();
    _checkCurrentConnection();
  }

  void _setupListeners() {
    _devicesSubscription = _printerService.devices.listen((devices) {
      setState(() {
        _devices = devices;
      });
    });

    _connectionSubscription = _printerService.connectionState.listen((state) {
      setState(() {
        _connectionState = state;
        _isConnecting = state == PrinterConnectionState.connecting;
      });
    });

    _deviceSubscription = _printerService.connectedDevice.listen((device) {
      setState(() {
        _connectedDevice = device;
      });
    });
  }

  void _checkCurrentConnection() {
    _connectedDevice = _printerService.currentDevice;
    if (_connectedDevice != null) {
      _connectionState = PrinterConnectionState.connected;
    }
  }

  @override
  void dispose() {
    _devicesSubscription?.cancel();
    _connectionSubscription?.cancel();
    _deviceSubscription?.cancel();
    super.dispose();
  }

  Future<void> _startScan() async {
    setState(() {
      _isScanning = true;
      _devices = [];
    });

    await _printerService.startScan();

    // Wait for scan to complete
    await Future.delayed(const Duration(seconds: 10));

    await _printerService.stopScan();

    setState(() {
      _isScanning = false;
    });
  }

  Future<void> _connectToDevice(PrinterDevice device) async {
    setState(() {
      _isConnecting = true;
    });

    final success = await _printerService.connect(device);

    if (success && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Connected to ${device.name}'),
          backgroundColor: AppColors.success,
        ),
      );
    } else if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to connect to ${device.name}'),
          backgroundColor: AppColors.error,
        ),
      );
    }

    setState(() {
      _isConnecting = false;
    });
  }

  Future<void> _disconnect() async {
    await _printerService.disconnect();

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Printer disconnected'),
        ),
      );
    }
  }

  Future<void> _testPrint() async {
    if (!_printerService.isConnected) return;

    final gen = EscPosGenerator(paperWidth: 48);
    gen.initialize();
    gen.header('TEST PRINT');
    gen.hr(char: '=');
    gen.textLn('Devadhwani App');
    gen.textLn('Printer Test');
    gen.hr();
    gen.textLn('If you can read this,');
    gen.textLn('your printer is working!');
    gen.hr(char: '=');
    gen.emptyLine(3);
    gen.partialCut();

    final success = await _printerService.printBytes(gen.build());

    if (success && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Test print sent successfully'),
          backgroundColor: AppColors.success,
        ),
      );
    } else if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Failed to print'),
          backgroundColor: AppColors.error,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Printer Settings'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Connection status card
            _ConnectionStatusCard(
              connectionState: _connectionState,
              connectedDevice: _connectedDevice,
              onDisconnect: _disconnect,
              onTestPrint: _testPrint,
            ),
            const SizedBox(height: 24),

            // Scan section
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Available Printers',
                  style: AppTextStyles.subtitle1,
                ),
                ElevatedButton.icon(
                  onPressed: _isScanning ? null : _startScan,
                  icon: _isScanning
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.bluetooth_searching, size: 18),
                  label: Text(_isScanning ? 'Scanning...' : 'Scan'),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Device list
            if (_devices.isEmpty && !_isScanning)
              _EmptyDeviceList(onScan: _startScan)
            else if (_devices.isEmpty && _isScanning)
              const _ScanningIndicator()
            else
              _DeviceList(
                devices: _devices,
                connectedDeviceId: _connectedDevice?.id,
                isConnecting: _isConnecting,
                onConnect: _connectToDevice,
              ),

            const SizedBox(height: 24),

            // Help section
            const _HelpSection(),
          ],
        ),
      ),
    );
  }
}

class _ConnectionStatusCard extends StatelessWidget {
  final PrinterConnectionState connectionState;
  final PrinterDevice? connectedDevice;
  final VoidCallback onDisconnect;
  final VoidCallback onTestPrint;

  const _ConnectionStatusCard({
    required this.connectionState,
    required this.connectedDevice,
    required this.onDisconnect,
    required this.onTestPrint,
  });

  @override
  Widget build(BuildContext context) {
    final isConnected = connectionState == PrinterConnectionState.connected;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: isConnected
                        ? AppColors.success.withOpacity(0.1)
                        : AppColors.textHint.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    isConnected ? Icons.print : Icons.print_disabled,
                    color: isConnected ? AppColors.success : AppColors.textHint,
                    size: 28,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        isConnected ? 'Connected' : 'Not Connected',
                        style: AppTextStyles.subtitle1.copyWith(
                          color: isConnected
                              ? AppColors.success
                              : AppColors.textSecondary,
                        ),
                      ),
                      if (connectedDevice != null)
                        Text(
                          connectedDevice!.name,
                          style: AppTextStyles.body2,
                        )
                      else
                        Text(
                          'No printer connected',
                          style: AppTextStyles.body2,
                        ),
                    ],
                  ),
                ),
                _ConnectionIndicator(state: connectionState),
              ],
            ),
            if (isConnected) ...[
              const SizedBox(height: 16),
              const Divider(),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: onTestPrint,
                      icon: const Icon(Icons.receipt_long, size: 18),
                      label: const Text('Test Print'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: onDisconnect,
                      icon: const Icon(Icons.link_off, size: 18),
                      label: const Text('Disconnect'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.error,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _ConnectionIndicator extends StatelessWidget {
  final PrinterConnectionState state;

  const _ConnectionIndicator({required this.state});

  @override
  Widget build(BuildContext context) {
    Color color;
    IconData icon;

    switch (state) {
      case PrinterConnectionState.connected:
        color = AppColors.success;
        icon = Icons.check_circle;
        break;
      case PrinterConnectionState.connecting:
        return const SizedBox(
          width: 24,
          height: 24,
          child: CircularProgressIndicator(strokeWidth: 2),
        );
      case PrinterConnectionState.error:
        color = AppColors.error;
        icon = Icons.error;
        break;
      case PrinterConnectionState.disconnected:
        color = AppColors.textHint;
        icon = Icons.circle_outlined;
        break;
    }

    return Icon(icon, color: color, size: 24);
  }
}

class _DeviceList extends StatelessWidget {
  final List<PrinterDevice> devices;
  final String? connectedDeviceId;
  final bool isConnecting;
  final ValueChanged<PrinterDevice> onConnect;

  const _DeviceList({
    required this.devices,
    required this.connectedDeviceId,
    required this.isConnecting,
    required this.onConnect,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListView.separated(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: devices.length,
        separatorBuilder: (_, __) => const Divider(height: 1),
        itemBuilder: (context, index) {
          final device = devices[index];
          final isConnected = device.id == connectedDeviceId;

          return ListTile(
            leading: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: isConnected
                    ? AppColors.success.withOpacity(0.1)
                    : AppColors.primary.withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(
                Icons.print,
                color: isConnected ? AppColors.success : AppColors.primary,
              ),
            ),
            title: Text(device.name),
            subtitle: Text(
              device.id,
              style: AppTextStyles.caption,
            ),
            trailing: isConnected
                ? const Chip(
                    label: Text('Connected'),
                    backgroundColor: AppColors.success,
                    labelStyle: TextStyle(color: Colors.white, fontSize: 12),
                  )
                : isConnecting
                    ? const SizedBox(
                        width: 24,
                        height: 24,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : TextButton(
                        onPressed: () => onConnect(device),
                        child: const Text('Connect'),
                      ),
          );
        },
      ),
    );
  }
}

class _EmptyDeviceList extends StatelessWidget {
  final VoidCallback onScan;

  const _EmptyDeviceList({required this.onScan});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          children: [
            const Icon(
              Icons.bluetooth_disabled,
              size: 48,
              color: AppColors.textHint,
            ),
            const SizedBox(height: 16),
            Text(
              'No printers found',
              style: AppTextStyles.subtitle1,
            ),
            const SizedBox(height: 8),
            Text(
              'Make sure your Bluetooth printer is turned on and in pairing mode',
              style: AppTextStyles.body2,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: onScan,
              icon: const Icon(Icons.bluetooth_searching),
              label: const Text('Scan for Printers'),
            ),
          ],
        ),
      ),
    );
  }
}

class _ScanningIndicator extends StatelessWidget {
  const _ScanningIndicator();

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          children: [
            const CircularProgressIndicator(),
            const SizedBox(height: 16),
            Text(
              'Scanning for printers...',
              style: AppTextStyles.subtitle1,
            ),
            const SizedBox(height: 8),
            Text(
              'This may take a few seconds',
              style: AppTextStyles.body2,
            ),
          ],
        ),
      ),
    );
  }
}

class _HelpSection extends StatelessWidget {
  const _HelpSection();

  @override
  Widget build(BuildContext context) {
    return Card(
      color: AppColors.info.withOpacity(0.1),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.help_outline, color: AppColors.info),
                const SizedBox(width: 8),
                Text(
                  'Printer Setup Help',
                  style: AppTextStyles.subtitle1.copyWith(color: AppColors.info),
                ),
              ],
            ),
            const SizedBox(height: 12),
            const _HelpItem(
              number: '1',
              text: 'Turn on your Bluetooth thermal printer',
            ),
            const _HelpItem(
              number: '2',
              text: 'Enable Bluetooth on your device',
            ),
            const _HelpItem(
              number: '3',
              text: 'Tap "Scan" to find nearby printers',
            ),
            const _HelpItem(
              number: '4',
              text: 'Tap "Connect" on your printer',
            ),
            const _HelpItem(
              number: '5',
              text: 'Use "Test Print" to verify connection',
            ),
          ],
        ),
      ),
    );
  }
}

class _HelpItem extends StatelessWidget {
  final String number;
  final String text;

  const _HelpItem({
    required this.number,
    required this.text,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 20,
            height: 20,
            decoration: BoxDecoration(
              color: AppColors.info,
              borderRadius: BorderRadius.circular(10),
            ),
            alignment: Alignment.center,
            child: Text(
              number,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 12,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(text, style: AppTextStyles.body2),
          ),
        ],
      ),
    );
  }
}
