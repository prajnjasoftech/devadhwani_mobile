import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get_it/get_it.dart';
import 'package:go_router/go_router.dart';

import '../../../config/theme/app_theme.dart';
import '../../../core/printing/printing.dart';

/// What the printer alert banner says.
class PrinterAlertData {
  final String title;
  final String message;

  /// Opens the receipt as a PDF instead. Gets a context under the app's
  /// navigator, so it can show a dialog from any screen.
  final void Function(BuildContext context)? onSavePdf;

  const PrinterAlertData({
    required this.title,
    required this.message,
    this.onSavePdf,
  });
}

/// A large banner shown at the top of every screen when a receipt could not
/// be printed. It stays until it is closed, a printer connects, a new
/// booking is started or saved, or a devotee is added.
class PrinterAlert {
  PrinterAlert._();

  static final ValueNotifier<PrinterAlertData?> current = ValueNotifier(null);

  static void show(PrinterAlertData data) => current.value = data;

  static void notConnected({
    required String receipt,
    void Function(BuildContext context)? onSavePdf,
  }) {
    show(PrinterAlertData(
      title: 'Printer not connected',
      message: '$receipt was not printed. Connect the printer and print it '
          'again${onSavePdf != null ? ', or save it as a PDF' : ''}.',
      onSavePdf: onSavePdf,
    ));
  }

  static void printFailed({
    required String receipt,
    void Function(BuildContext context)? onSavePdf,
  }) {
    show(PrinterAlertData(
      title: 'Printing failed',
      message: '$receipt could not be printed. Check that the printer is on '
          'and has paper${onSavePdf != null ? ', or save it as a PDF' : ''}.',
      onSavePdf: onSavePdf,
    ));
  }

  static void clear() => current.value = null;
}

/// Puts the [PrinterAlert] banner above the app's screens. Used from
/// MaterialApp.builder, so it shows over every page and dialog.
class PrinterAlertHost extends StatefulWidget {
  final GoRouter router;
  final Widget child;

  const PrinterAlertHost(
      {super.key, required this.router, required this.child});

  @override
  State<PrinterAlertHost> createState() => _PrinterAlertHostState();
}

class _PrinterAlertHostState extends State<PrinterAlertHost> {
  StreamSubscription<PrinterConnectionState>? _connection;

  @override
  void initState() {
    super.initState();
    // A printer connecting answers the alert.
    final sl = GetIt.instance;
    if (sl.isRegistered<PrinterService>()) {
      _connection = sl<PrinterService>().connectionState.listen((state) {
        if (state == PrinterConnectionState.connected) PrinterAlert.clear();
      });
    }
  }

  @override
  void dispose() {
    _connection?.cancel();
    super.dispose();
  }

  BuildContext? get _navigatorContext =>
      widget.router.routerDelegate.navigatorKey.currentContext;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<PrinterAlertData?>(
      valueListenable: PrinterAlert.current,
      builder: (context, data, child) {
        return Column(
          children: [
            AnimatedSize(
              duration: const Duration(milliseconds: 250),
              curve: Curves.easeOutCubic,
              alignment: Alignment.topCenter,
              child: data == null
                  ? const SizedBox(width: double.infinity)
                  : _PrinterAlertBanner(
                      data: data,
                      onConnect: () {
                        widget.router.push('/settings/printer');
                      },
                      onSavePdf: data.onSavePdf == null
                          ? null
                          : () {
                              final nav = _navigatorContext;
                              if (nav != null) data.onSavePdf!(nav);
                            },
                      onClose: PrinterAlert.clear,
                    ),
            ),
            // The banner already pads for the status bar, so the page
            // below it must not pad again.
            Expanded(
              child: data == null
                  ? child!
                  : MediaQuery.removePadding(
                      context: context,
                      removeTop: true,
                      child: child!,
                    ),
            ),
          ],
        );
      },
      child: widget.child,
    );
  }
}

class _PrinterAlertBanner extends StatelessWidget {
  final PrinterAlertData data;
  final VoidCallback onConnect;
  final VoidCallback? onSavePdf;
  final VoidCallback onClose;

  const _PrinterAlertBanner({
    required this.data,
    required this.onConnect,
    required this.onSavePdf,
    required this.onClose,
  });

  @override
  Widget build(BuildContext context) {
    const red = AppColors.error;
    return Material(
      color: red,
      elevation: 6,
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 8, 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.18),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.print_disabled_outlined,
                      color: Colors.white,
                      size: 30,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          data.title,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 20,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          data.message,
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.95),
                            fontSize: 15,
                            height: 1.35,
                          ),
                        ),
                      ],
                    ),
                  ),
                  // No tooltip: the banner sits above the navigator, where there is
                  // no Overlay for one.
                  Semantics(
                    label: 'Close',
                    button: true,
                    child: IconButton(
                      onPressed: onClose,
                      icon: const Icon(Icons.close, color: Colors.white),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Padding(
                padding: const EdgeInsets.only(left: 58, right: 8),
                child: Wrap(
                  spacing: 10,
                  runSpacing: 8,
                  children: [
                    ElevatedButton.icon(
                      onPressed: onConnect,
                      icon: const Icon(Icons.bluetooth_searching, size: 18),
                      label: const Text('Connect printer'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.white,
                        foregroundColor: red,
                        padding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 12),
                      ),
                    ),
                    if (onSavePdf != null)
                      OutlinedButton.icon(
                        onPressed: onSavePdf,
                        icon:
                            const Icon(Icons.picture_as_pdf_outlined, size: 18),
                        label: const Text('Save as PDF'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.white,
                          side: const BorderSide(color: Colors.white),
                          padding: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 12),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
