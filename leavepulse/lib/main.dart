import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:leavepulse/utils/app_colors.dart';
import 'package:provider/provider.dart';

import 'package:leavepulse/config/firebase_config.dart';
import 'package:leavepulse/config/supabase_config.dart';
import 'package:leavepulse/routes/app_router.dart';
import 'package:leavepulse/services/notification_service.dart';
import 'package:leavepulse/provider/notification_provider.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  if (kDebugMode) {
    print('🚀 Starting LeavePulse app...');
  }
  
  try {
    // Initialize Firebase
    await FirebaseConfig.initialize();
    
    // Initialize Supabase
    await SupabaseConfig.initialize();
    
    // Start notification system
    _initializeNotificationSystem();
    
    runApp(const MyApp());
  } catch (e) {
    // Handle initialization errors gracefully
    if (kDebugMode) {
      print('❌ App initialization failed: $e');
    }
    // Fallback: run app anyway (some features might not work)
    runApp(const MyApp());
  }
}

void _initializeNotificationSystem() {
  try {
    // Start watching for leave request changes
    NotificationService.watchLeaveRequestsForNotifications();
    if (kDebugMode) print('✅ Notification system initialized successfully');
  } catch (e) {
    if (kDebugMode) print('⚠️ Notification system initialization: $e');
  }
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  String _initialRoute = AppRoutes.welcome;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _checkFirstTimeUser();
  }

  Future<void> _checkFirstTimeUser() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final bool isFirstTime = prefs.getBool('isFirstTime') ?? true;
      
      if (kDebugMode) {
        print('📱 First time user: $isFirstTime');
      }
      
      setState(() {
        _initialRoute = isFirstTime ? AppRoutes.welcome : AppRoutes.login;
        _isLoading = false;
      });

      // Mark as not first time after checking
      if (isFirstTime) {
        await prefs.setBool('isFirstTime', false);
        if (kDebugMode) print('✅ Marked as returning user');
      }
    } catch (e) {
      if (kDebugMode) print('❌ Error checking first time user: $e');
      // Fallback to welcome screen on error
      setState(() {
        _initialRoute = AppRoutes.welcome;
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    // Show loading indicator while checking first time status
    if (_isLoading) {
      return MaterialApp(
        debugShowCheckedModeBanner: false,
        home: Scaffold(
          backgroundColor: AppColors.background,
          body: Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                CircularProgressIndicator(
                  color: AppColors.primary,
                ),
                const SizedBox(height: 20),
                Text(
                  'Loading...',
                  style: TextStyle(
                    color: AppColors.primary,
                    fontSize: 16,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return LeaveManagementApp(initialRoute: _initialRoute);
  }

  @override
  void dispose() {
    // Clean up notification service when app closes
    NotificationService.dispose();
    super.dispose();
  }
}

class LeaveManagementApp extends StatelessWidget {
  final String initialRoute;
  
  const LeaveManagementApp({super.key, required this.initialRoute});

  @override
  Widget build(BuildContext context) {
    if (kDebugMode) {
      print('🚀 Starting app with initial route: $initialRoute');
    }
    
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => NotificationProvider()),
        // Add other providers here as needed
      ],
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        title: 'Leave Management System',
        theme: ThemeData(
          primaryColor: AppColors.primary,
          colorScheme: ColorScheme.fromSwatch(
            primarySwatch: _createMaterialColor(AppColors.primary),
            backgroundColor: AppColors.background,
          ),
          scaffoldBackgroundColor: AppColors.background,
          appBarTheme: AppBarTheme(
            backgroundColor: AppColors.primary,
            elevation: 0,
            iconTheme: const IconThemeData(color: Colors.white),
            titleTextStyle: const TextStyle(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.w600,
            ),
          ),
          
          buttonTheme: ButtonThemeData(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          ),
          elevatedButtonTheme: ElevatedButtonThemeData(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            ),
          ),
          outlinedButtonTheme: OutlinedButtonThemeData(
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.primary,
              side: const BorderSide(color: AppColors.primary),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            ),
          ),
          inputDecorationTheme: InputDecorationTheme(
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: const BorderSide(color: AppColors.border),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: const BorderSide(color: AppColors.primary),
            ),
            filled: true,
            fillColor: AppColors.background,
          ),
          visualDensity: VisualDensity.adaptivePlatformDensity,
        ),
        // Use the determined initial route
        initialRoute: initialRoute,
        onGenerateRoute: AppRoutes.generateRoute,
      ),
    );
  }

  static MaterialColor _createMaterialColor(Color color) {
    List<double> strengths = <double>[.05];
    Map<int, Color> swatch = {};
    final int r = color.red, g = color.green, b = color.blue;

    for (int i = 1; i < 10; i++) {
      strengths.add(0.1 * i);
    }

    for (var strength in strengths) {
      final double ds = 0.5 - strength;
      swatch[(strength * 1000).round()] = Color.fromRGBO(
        r + ((ds < 0 ? r : (255 - r)) * ds).round(),
        g + ((ds < 0 ? g : (255 - g)) * ds).round(),
        b + ((ds < 0 ? b : (255 - b)) * ds).round(),
        1,
      );
    }

    return MaterialColor(color.value, swatch);
  }
}