import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:agro_connect/core/theme/app_theme.dart';
import 'package:agro_connect/core/routes/app_routes.dart';
import 'package:agro_connect/core/providers/auth_provider.dart';
import 'package:agro_connect/core/providers/theme_provider.dart';
import 'package:agro_connect/core/services/local_product_storage.dart';
import 'package:agro_connect/features/reviews/services/review_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Supabase.initialize(
    url: 'https://nptnisllrrylrfoboyuw.supabase.co',
    anonKey:
        'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6Im5wdG5pc2xscnJ5bHJmb2JveXV3Iiwicm9sZSI6ImFub24iLCJpYXQiOjE3NjA3MDI3NTksImV4cCI6MjA3NjI3ODc1OX0.bxVzZkmSlM2hwhXvbwp-CnRAcbt_ty2SeaNXzBQUQBE',
  );

  await Hive.initFlutter();

  // Initialize local product storage for offline mode
  await LocalProductStorage.init();

  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => ThemeProvider()),
        ChangeNotifierProvider(create: (_) => AuthProvider()),
        Provider(create: (_) => ReviewService()),
      ],
      child: Consumer<ThemeProvider>(
        builder:
            (context, themeProvider, _) => MaterialApp(
              title: 'AgroConnect',
              theme: AppTheme.lightTheme(),
              darkTheme: AppTheme.darkTheme(),
              themeMode: themeProvider.themeMode,
              debugShowCheckedModeBanner: false,
              onGenerateRoute: AppRoutes.onGenerateRoute,
              initialRoute: AppRoutes.splash,
              builder: (context, child) {
                return ScrollConfiguration(
                  behavior: const ScrollBehavior().copyWith(
                    physics: const BouncingScrollPhysics(),
                    overscroll: true,
                  ),
                  child: child!,
                );
              },
            ),
      ),
    );
  }
}
