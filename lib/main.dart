import "package:flutter/foundation.dart";
import "package:firebase_core/firebase_core.dart";
import "package:firebase_auth/firebase_auth.dart";
import "package:material_ui/material_ui.dart";
import "package:sqflite/sqflite.dart";
import "package:sqflite_common_ffi_web/sqflite_ffi_web.dart";
import "screens/home_page.dart";
import "screens/login_page.dart";
import "services/storage_service.dart";
import "utils/app_theme.dart";

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (kIsWeb) {
    databaseFactory = databaseFactoryFfiWeb;
  } else {
    await Firebase.initializeApp();
  }
  await StorageService.clearPreviousAccountCache();
  final loggedIn = FirebaseAuth.instance.currentUser != null;
  themeNotifier.value = await StorageService.getThemeMode();
  runApp(JentikCareApp(loggedIn: loggedIn));
}

class JentikCareApp extends StatelessWidget {
  final bool loggedIn;
  const JentikCareApp({super.key, required this.loggedIn});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: themeNotifier,
      builder: (_, mode, _) => MaterialApp(
        debugShowCheckedModeBanner: false,
        title: "JentikCare",
        theme: AppTheme.light,
        darkTheme: AppTheme.dark,
        themeMode: mode,
        initialRoute: loggedIn ? "/home" : "/login",
        routes: {
          "/login": (_) => const LoginPage(),
          "/home": (_) => const HomePage(),
        },
      ),
    );
  }
}
