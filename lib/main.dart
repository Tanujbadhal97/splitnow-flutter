import 'package:flutter/material.dart';

import 'screens/auth_screen.dart';
import 'screens/home_shell.dart';
import 'services/splitnow_store.dart';
import 'theme/splitnow_theme.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const SplitNowApp());
}

class SplitNowApp extends StatefulWidget {
  const SplitNowApp({super.key});

  @override
  State<SplitNowApp> createState() => _SplitNowAppState();
}

class _SplitNowAppState extends State<SplitNowApp> with WidgetsBindingObserver {
  final SplitNowStore _store = SplitNowStore();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _store.init();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _store.setAppActive(state == AppLifecycleState.resumed);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _store.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _store,
      builder: (context, _) {
        return MaterialApp(
          title: 'SplitNow',
          debugShowCheckedModeBanner: false,
          theme: buildSplitNowTheme(),
          home: _store.booting
              ? const Scaffold(
                  body: Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        SplitNowLogo(size: 74),
                        SizedBox(height: 18),
                        CircularProgressIndicator(color: SplitNowColors.mint),
                      ],
                    ),
                  ),
                )
              : (_store.isSignedIn ? HomeShell(store: _store) : AuthScreen(store: _store)),
        );
      },
    );
  }
}
