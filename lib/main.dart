import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'aesthetic_screen.dart';
import 'auth_screen.dart';
import 'database.dart';
import 'models.dart';
import 'theme.dart';
import 'theme_prefs.dart';
import 'wardrobe_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  db = await AppDatabase.open();

  var initialDarkMode = true;
  try {
    initialDarkMode = await ThemePrefs.loadThemeMode();
  } catch (_) {
    // A secure-storage failure should not prevent access to the local wardrobe.
  }
  runApp(StyleApp(initialDarkMode: initialDarkMode));
}

class StyleApp extends StatefulWidget {
  const StyleApp({super.key, required this.initialDarkMode});

  final bool initialDarkMode;

  @override
  State<StyleApp> createState() => _StyleAppState();
}

class _StyleAppState extends State<StyleApp> {
  User? _user;
  bool _changingStyle = false;
  late bool _isDarkMode = widget.initialDarkMode;

  void _onLogin(User user) => setState(() {
    _user = user;
    _changingStyle = false;
  });

  void _onAestheticSaved(String id) => setState(() {
    _user = User(_user!.id, _user!.email, id);
    _changingStyle = false;
  });

  void _logout() => setState(() {
    _user = null;
    _changingStyle = false;
  });

  Future<void> _toggleTheme() async {
    final nextValue = !_isDarkMode;
    setState(() => _isDarkMode = nextValue);
    try {
      await ThemePrefs.saveThemeMode(_isDarkMode);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Theme changed, but the preference could not be saved.')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final aesthetic = aestheticById(_user?.aesthetic);
    final accent = aesthetic == null ? AppColors.brand : Color(aesthetic.color);

    Widget screen;
    if (_user == null) {
      screen = AuthScreen(onLogin: _onLogin);
    } else if (_user!.aesthetic == null || _changingStyle) {
      screen = AestheticPickerScreen(
        user: _user!,
        onSaved: _onAestheticSaved,
        onCancel: _user!.aesthetic == null
            ? null
            : () => setState(() => _changingStyle = false),
        onLogout: _logout,
      );
    } else {
      screen = WardrobeScreen(
        key: ValueKey('${_user!.id}-${_user!.aesthetic}'),
        user: _user!,
        onChangeStyle: () => setState(() => _changingStyle = true),
        onLogout: _logout,
        isDarkMode: _isDarkMode,
        onToggleTheme: _toggleTheme,
      );
    }

    return MaterialApp(
      title: 'StyleTS',
      debugShowCheckedModeBanner: false,
      theme: appTheme(accent, isDark: _isDarkMode),
      builder: (context, child) => AnnotatedRegion<SystemUiOverlayStyle>(
        value: (_isDarkMode ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark).copyWith(
          statusBarColor: Colors.transparent,
          systemNavigationBarColor: _isDarkMode ? AppColors.bg : AppColors.lightBg,
          systemNavigationBarIconBrightness: _isDarkMode ? Brightness.light : Brightness.dark,
        ),
        child: child!,
      ),
      home: AnimatedSwitcher(
        duration: const Duration(milliseconds: 350),
        switchInCurve: Curves.easeOutCubic,
        switchOutCurve: Curves.easeInCubic,
        transitionBuilder: (child, animation) => FadeTransition(
          opacity: animation,
          child: SlideTransition(
            position: Tween(begin: const Offset(0, 0.03), end: Offset.zero).animate(animation),
            child: child,
          ),
        ),
        child: screen,
      ),
    );
  }
}
