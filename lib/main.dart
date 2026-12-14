import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'pages/home_shell.dart';
import 'pages/login_page.dart';
import 'services/auth_service.dart';
import 'services/tema_service.dart';
import 'theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('id_ID');
  await TemaService.instance.muat();
  await AuthService.instance.muatSesi();
  runApp(const ArusApp());
}

class ArusApp extends StatefulWidget {
  const ArusApp({super.key});

  @override
  State<ArusApp> createState() => _ArusAppState();
}

class _ArusAppState extends State<ArusApp> with WidgetsBindingObserver {
  final _tema = TemaService.instance;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _tema.addListener(_berubah);
  }

  @override
  void dispose() {
    _tema.removeListener(_berubah);
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  void _berubah() => setState(() {});

  /// Mode "ikuti sistem" ikut berubah saat pengguna mengganti tema perangkat.
  @override
  void didChangePlatformBrightness() {
    if (_tema.mode == ThemeMode.system) setState(() {});
  }

  bool get _terang {
    switch (_tema.mode) {
      case ThemeMode.light:
        return true;
      case ThemeMode.dark:
        return false;
      case ThemeMode.system:
        return WidgetsBinding.instance.platformDispatcher.platformBrightness ==
            Brightness.light;
    }
  }

  @override
  Widget build(BuildContext context) {
    final terang = _terang;
    AppColors.gunakan(terang: terang);
    SystemChrome.setSystemUIOverlayStyle(AppTheme.overlay);

    return MaterialApp(
      title: 'Arus',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.bangun(),
      themeAnimationDuration: Duration.zero,
      locale: const Locale('id', 'ID'),
      supportedLocales: const [Locale('id', 'ID'), Locale('en', 'US')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      // Ukuran teks sistem dibatasi agar tata letak tidak pecah.
      builder: (context, child) => MediaQuery.withClampedTextScaling(
        minScaleFactor: 0.85,
        maxScaleFactor: 1.3,
        child: ColoredBox(
          color: AppColors.background,
          child: SizedBox.expand(child: child!),
        ),
      ),
      home: AuthService.instance.current != null
          ? const HomeShell()
          : const LoginPage(),
    );
  }
}
