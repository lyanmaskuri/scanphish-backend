import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'theme/app_theme.dart';
import 'screens/welcome_page.dart';
import 'screens/email_confirmed_page.dart';
import 'package:app_links/app_links.dart';
import 'screens/reset_password_page.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Supabase.initialize(
    url: 'https://zilavlrjmyogqwwlwxqd.supabase.co',
    publishableKey: 'sb_publishable_KxcMzuljS15cpNKhuV5bnw__jym08jD',
  );
  runApp(const ScanPhishApp());
}

class ScanPhishApp extends StatefulWidget {
  const ScanPhishApp({super.key});

  @override
  State<ScanPhishApp> createState() => _ScanPhishAppState();
}

class _ScanPhishAppState extends State<ScanPhishApp> {
  final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

  final AppLinks _appLinks = AppLinks();

  @override
  void initState() {
    super.initState();

    _listenToDeepLinks();

    Supabase.instance.client.auth.onAuthStateChange.listen((data) {
      if (data.event == AuthChangeEvent.passwordRecovery) {
        _openResetPasswordPage();
      }
    });
  }

  Future<void> _listenToDeepLinks() async {
    try {
      final initialUri = await _appLinks.getInitialLink();

      if (initialUri != null) {
        _handleDeepLink(initialUri);
      }

      _appLinks.uriLinkStream.listen((uri) {
        _handleDeepLink(uri);
      });
    } catch (e) {
      debugPrint('Deep link error: $e');
    }
  }

  void _handleDeepLink(Uri uri) {
    debugPrint('Received deep link: $uri');

    if (uri.scheme == 'scanphish' && uri.host == 'reset-password') {
      _openResetPasswordPage();
    }
  }

  void _openResetPasswordPage() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final navigator = navigatorKey.currentState;

      if (navigator == null) return;

      navigator.pushAndRemoveUntil(
        MaterialPageRoute(builder: (context) => const ResetPasswordPage()),
        (route) => false,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      navigatorKey: navigatorKey,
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
