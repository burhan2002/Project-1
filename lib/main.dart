import 'screens/home/student_dashboard.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'screens/login/login_page.dart';
import 'screens/login/reset_password_page.dart';
import 'screens/faculty/faculty_dashboard.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'services/system_notification_service.dart';
import 'services/app_notification_service.dart';
import 'package:flutter/foundation.dart';

final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();
final GlobalKey<MyAppState> myAppKey = GlobalKey<MyAppState>();

bool formSignInInProgress = false;
bool passwordRecoveryInProgress = false;

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Supabase.initialize(
    url: 'https://xjzscglqgnefqtjusdmt.supabase.co',
    anonKey: 'sb_publishable_FlwmzbtbdjE9-j6O5d9siA_hbMLNT_2',
  );
  print('DEBUG: Supabase initialized');

  if (!kIsWeb) {
    try {
      await SystemNotificationService.init();
      await SystemNotificationService.requestPermissions();
      print('DEBUG: Notifications initialized');
    } catch (e) {
      print('DEBUG: Notification error: $e');
    }
  }

  runApp(MyApp(key: myAppKey));
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => MyAppState();
}

class MyAppState extends State<MyApp> {
  ThemeMode _themeMode = ThemeMode.light;

  @override
  void initState() {
    super.initState();
    _loadTheme();

    final notificationService = AppNotificationService();
    final currentUser = Supabase.instance.client.auth.currentUser;
    if (currentUser != null) {
      notificationService.startListening(currentUser.id);
    }

    Supabase.instance.client.auth.onAuthStateChange.listen((data) async {
      if (data.event == AuthChangeEvent.signedIn) {
        final user = data.session?.user;
        if (user != null) {
          notificationService.startListening(user.id);
        }
      } else if (data.event == AuthChangeEvent.signedOut) {
        notificationService.stopListening();
      }

      if (data.event == AuthChangeEvent.passwordRecovery) {
        passwordRecoveryInProgress = true;
        navigatorKey.currentState?.pushAndRemoveUntil(
          MaterialPageRoute(builder: (_) => const ResetPasswordPage()),
          (route) => false,
        );
      } else if (data.event == AuthChangeEvent.signedIn) {
        final user = data.session?.user;

        if (user != null &&
            !formSignInInProgress &&
            !passwordRecoveryInProgress) {
          await Supabase.instance.client.auth.signOut();
          navigatorKey.currentState?.pushAndRemoveUntil(
            MaterialPageRoute(
              builder: (_) => const LoginPage(emailConfirmed: true),
            ),
            (route) => false,
          );
        }

        passwordRecoveryInProgress = false;
      }
    });
  }

  Future<void> _loadTheme() async {
    final prefs = await SharedPreferences.getInstance();
    final isDark = prefs.getBool('isDark') ?? false;
    setState(() {
      _themeMode = isDark ? ThemeMode.dark : ThemeMode.light;
    });
  }

  void updateTheme(ThemeMode themeMode) async {
    setState(() {
      _themeMode = themeMode;
    });
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('isDark', themeMode == ThemeMode.dark);
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      navigatorKey: navigatorKey,
      title: 'LEARNSPHERE',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.indigo),
        useMaterial3: true,
        appBarTheme: const AppBarTheme(backgroundColor: Color(0xFF87CEEB)),
      ),
      darkTheme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        scaffoldBackgroundColor: Colors.black,
        canvasColor: Colors.black,
        cardColor: Colors.black,
        dialogBackgroundColor: Colors.black,
        colorScheme: const ColorScheme.dark(
          primary: Colors.white,
          onPrimary: Colors.black,
          secondary: Colors.white,
          onSecondary: Colors.black,
          surface: Colors.black,
          onSurface: Colors.white,
          background: Colors.black,
          onBackground: Colors.white,
        ),
        textTheme: const TextTheme(
          bodyLarge: TextStyle(color: Colors.white),
          bodyMedium: TextStyle(color: Colors.white),
          bodySmall: TextStyle(color: Colors.white70),
          titleLarge: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
          titleMedium: TextStyle(color: Colors.white),
          titleSmall: TextStyle(color: Colors.white70),
          headlineLarge: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
          headlineMedium: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
          headlineSmall: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: Colors.black,
          foregroundColor: Colors.white,
          elevation: 0,
          iconTheme: IconThemeData(color: Colors.white),
        ),
        cardTheme: CardThemeData(
          color: Colors.black,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: const BorderSide(color: Colors.white24),
          ),
        ),
        dialogTheme: DialogThemeData(
          backgroundColor: Colors.black,
          titleTextStyle: const TextStyle(
            color: Colors.white,
            fontSize: 20,
            fontWeight: FontWeight.bold,
          ),
          contentTextStyle: const TextStyle(color: Colors.white70),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
        ),
        bottomSheetTheme: const BottomSheetThemeData(
          backgroundColor: Colors.black,
        ),
        drawerTheme: const DrawerThemeData(backgroundColor: Colors.black),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: Colors.white.withOpacity(0.05),
          hintStyle: const TextStyle(color: Colors.white38),
          labelStyle: const TextStyle(color: Colors.white70),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: Colors.white24),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: Colors.white12),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: Colors.white),
          ),
        ),
      ),
      themeMode: _themeMode,
      home: FutureBuilder<Map<String, dynamic>>(
        future: _checkLoginStatus(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Scaffold(
              body: Center(child: CircularProgressIndicator()),
            );
          }
          if (snapshot.data?['isLoggedIn'] == true) {
            final email = (snapshot.data?['userEmail'] ?? '')
                .toString()
                .toLowerCase();
            final user = Supabase.instance.client.auth.currentUser;
            final role = user?.userMetadata?['role'] ?? 'student';
            if (role == 'faculty') {
              return const FacultyDashboard();
            }
            return NextPage(userEmail: email, userId: user?.id ?? '');
          }
          return const LoginPage();
        },
      ),
    );
  }

  Future<Map<String, dynamic>> _checkLoginStatus() async {
    final user = Supabase.instance.client.auth.currentUser;
    final isLoggedIn = user != null;
    final userEmail = user?.email?.toLowerCase() ?? '';
    return {'isLoggedIn': isLoggedIn, 'userEmail': userEmail};
  }
}
