import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'core/database/planner_repository.dart';
import 'core/database/app_database.dart';
import 'screens/auth_screen.dart';
import 'screens/planner_shell.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const SmartStudentPlannerApp());
}

class SmartStudentPlannerApp extends StatefulWidget {
  const SmartStudentPlannerApp({super.key});

  @override
  State<SmartStudentPlannerApp> createState() => _SmartStudentPlannerAppState();
}

class _SmartStudentPlannerAppState extends State<SmartStudentPlannerApp> {
  int? _userId;
  String _userName = '';
  bool _darkMode = false;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _restoreSession();
  }

  Future<void> _restoreSession() async {
    try {
      await AppDatabase.instance.database;
      final prefs = await SharedPreferences.getInstance();
      final id = prefs.getInt('remembered_user_id');
      if (id != null) {
        final user = await PlannerRepository.instance.user(id);
        if (user != null) {
          _userId = id;
          _userName = user['full_name']! as String;
          _darkMode =
              (await PlannerRepository.instance.getSetting(id, 'dark_mode')) ==
              'true';
        } else {
          await prefs.remove('remembered_user_id');
        }
      }
    } catch (error) {
      debugPrint('Could not restore local session: $error');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _authenticated(Map<String, Object?> user, bool remember) {
    final id = user['id']! as int;
    setState(() {
      _userId = id;
      _userName = user['full_name']! as String;
    });
    SharedPreferences.getInstance().then((prefs) {
      if (remember) {
        prefs.setInt('remembered_user_id', id);
      } else {
        prefs.remove('remembered_user_id');
      }
    });
    PlannerRepository.instance.getSetting(id, 'dark_mode').then((value) {
      if (mounted) setState(() => _darkMode = value == 'true');
    });
  }

  void _logout() {
    SharedPreferences.getInstance().then(
      (prefs) => prefs.remove('remembered_user_id'),
    );
    setState(() {
      _userId = null;
      _userName = '';
    });
  }

  @override
  Widget build(BuildContext context) {
    const pink = Color(0xFFEC4899);
    return MaterialApp(
      title: 'Smart Student Planner',
      debugShowCheckedModeBanner: false,
      themeMode: _darkMode ? ThemeMode.dark : ThemeMode.light,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: pink,
          primary: pink,
          surface: const Color(0xFFFFF7FB),
        ),
        scaffoldBackgroundColor: const Color(0xFFFFF7FB),
        appBarTheme: const AppBarTheme(
          backgroundColor: Color(0xFFFFF7FB),
          surfaceTintColor: Colors.transparent,
          centerTitle: false,
        ),
        cardTheme: CardThemeData(
          color: Colors.white,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: const Color(0xFFFFF7FB),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: BorderSide.none,
          ),
        ),
      ),
      darkTheme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: pink,
          brightness: Brightness.dark,
        ),
        cardTheme: CardThemeData(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
        ),
        inputDecorationTheme: InputDecorationTheme(
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
        ),
      ),
      home: _loading
          ? const Scaffold(body: Center(child: CircularProgressIndicator()))
          : _userId == null
          ? AuthScreen(onAuthenticated: _authenticated)
          : PlannerShell(
              userId: _userId!,
              userName: _userName,
              darkMode: _darkMode,
              onThemeChanged: (value) async {
                await PlannerRepository.instance.setSetting(
                  _userId!,
                  'dark_mode',
                  value.toString(),
                );
                if (mounted) setState(() => _darkMode = value);
              },
              onLogout: _logout,
            ),
    );
  }
}
