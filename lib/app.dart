import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'config/routes/app_router.dart';
import 'config/theme/app_theme.dart';
import 'presentation/bloc/auth/auth_bloc.dart';
import 'presentation/widgets/common/printer_alert.dart';

class DevadhwaniApp extends StatefulWidget {
  const DevadhwaniApp({super.key});

  @override
  State<DevadhwaniApp> createState() => _DevadhwaniAppState();
}

class _DevadhwaniAppState extends State<DevadhwaniApp> {
  late final AppRouter _appRouter;

  @override
  void initState() {
    super.initState();
    _appRouter = AppRouter(context.read<AuthBloc>());
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'Devadhwani',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      routerConfig: _appRouter.router,
      // The printer alert banner sits above every screen and dialog.
      builder: (context, child) => PrinterAlertHost(
        router: _appRouter.router,
        child: child ?? const SizedBox.shrink(),
      ),
    );
  }
}
