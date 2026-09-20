import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'theme/app_theme.dart';
import 'screens/welcome_page.dart';
import 'screens/email_confirmed_page.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Supabase.initialize(
    url: 'https://zilavlrjmyogqwwlwxqd.supabase.co',
    anonKey: 'sb_publishable_KxcMzuljS15cpNKhuV5bnw__jym08jD',
  );
  runApp(const ScanPhishApp());
}

class ScanPhishApp extends StatelessWidget {
  const ScanPhishApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'ScanPhish',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.darkTheme,
      home:
          Uri.base.queryParameters.containsKey('code')
              ? const EmailConfirmedPage()
              : const WelcomePage(),
    );
  }
}
