import 'package:flutter/material.dart';

import 'screens/home_shell.dart';
import 'services/app_controller.dart';
import 'theme/bantu_theme.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const BantuWorldApp());
}

class BantuWorldApp extends StatefulWidget {
  final AppController? controller;

  const BantuWorldApp({super.key, this.controller});

  @override
  State<BantuWorldApp> createState() => _BantuWorldAppState();
}

class _BantuWorldAppState extends State<BantuWorldApp> {
  late final AppController _controller;
  late final bool _ownsController;

  @override
  void initState() {
    super.initState();
    _ownsController = widget.controller == null;
    _controller = widget.controller ?? AppController();
    _controller.loadPreferences();
  }

  @override
  void dispose() {
    if (_ownsController) {
      _controller.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        return MaterialApp(
          title: 'BantuWorld — Línguas Moçambicanas',
          debugShowCheckedModeBanner: false,
          theme: BantuTheme.buildTheme(
            highContrast: _controller.highContrast,
            easyReading: _controller.easyReading,
          ),
          builder: (context, child) {
            final mediaQuery = MediaQuery.of(context);
            return MediaQuery(
              data: mediaQuery.copyWith(
                textScaler: TextScaler.linear(_controller.textScale),
              ),
              child: child ?? const SizedBox.shrink(),
            );
          },
          home: HomeShell(controller: _controller),
        );
      },
    );
  }
}
