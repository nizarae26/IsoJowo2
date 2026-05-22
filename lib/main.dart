import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'screens/home_screen.dart';
import 'theme/app_theme.dart';
import 'providers/theme_notifier.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // FIX: Hapus ekor '/rest/v1/' di akhir URL agar rute PostgREST tidak dobel
  await Supabase.initialize(
    url: 'https://daoasfdxljwwebaqtdfr.supabase.co',
    anonKey:
        'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6ImRhb2FzZmR4bGp3d2ViYXF0ZGZyIiwicm9sZSI6ImFub24iLCJpYXQiOjE3NzkxMDA3NTAsImV4cCI6MjA5NDY3Njc1MH0.qMQkJct-7-o0DGCJgRDuhGoH5KJx8dVVh-EchG2b6kc',
  );

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: ThemeNotifier.instance,
      builder: (context, themeMode, _) {
        return MaterialApp(
          title: 'IsoJowo',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.lightTheme,
          darkTheme: AppTheme.darkTheme,
          themeMode: themeMode,
          home: const HomeScreen(),
        );
      },
    );
  }
}
