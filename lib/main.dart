import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'carrusel_info.dart'; // 👈 Nuevo carrusel
import 'almacenar_alertas.dart';
import 'home_screen.dart';
import 'login.dart';
import 'firebase_options.dart';

// Inicialización del plugin de notificaciones locales
final FlutterLocalNotificationsPlugin localNotificationsPlugin =
FlutterLocalNotificationsPlugin();

const AndroidNotificationChannel channel = AndroidNotificationChannel(
  'high_importance_channel',
  'High Importance Notifications',
  description: 'Este canal muestra notificaciones importantes',
  importance: Importance.max,
);

@pragma('vm:entry-point')
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  print('🌙 Background message recibido: ${message.messageId}');
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  await AlertStorage().init();

  // Inicializar notificaciones locales
  await localNotificationsPlugin.initialize(
    const InitializationSettings(
      android: AndroidInitializationSettings('@mipmap/ic_launcher'),
    ),
    onDidReceiveNotificationResponse: (payload) {
      print('🖱️ Notificación tocada con payload: ${payload.payload}');
    },
  );

  // Crear canal Android
  await localNotificationsPlugin
      .resolvePlatformSpecificImplementation<
      AndroidFlutterLocalNotificationsPlugin>()
      ?.createNotificationChannel(channel);

  // Mostrar alertas en Android incluso en foreground
  await FirebaseMessaging.instance.setForegroundNotificationPresentationOptions(
    alert: false, // desactivar notificaciones automáticas en foreground
    badge: true,
    sound: true,
  );

  // Handler background
  FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);

  // 🔔 Manejo de notificaciones en foreground
  FirebaseMessaging.onMessage.listen((message) {
    final data = message.data;

    final title = message.notification?.title ?? data['title'] ?? '🔔 Alerta';
    final body =
        message.notification?.body ?? data['body'] ?? 'Mensaje recibido';

    localNotificationsPlugin.show(
      DateTime.now().millisecondsSinceEpoch ~/ 1000,
      title,
      body,
      const NotificationDetails(
        android: AndroidNotificationDetails(
          'high_importance_channel',
          'High Importance Notifications',
          channelDescription: 'Este canal muestra notificaciones importantes',
          importance: Importance.max,
          priority: Priority.high,
          icon: '@mipmap/ic_launcher',
        ),
      ),
      payload: data['route'] ?? '',
    );

    // 🚨 Guardar alerta en almacenamiento local
    AlertStorage().agregarAlerta('$title - $body');

    print('📬 Notificación en foreground: $title');
  });

  FirebaseMessaging.onMessageOpenedApp.listen((message) {
    print('➡️ Se abrió desde notificación: ${message.data}');
  });

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Monitor de Alertas',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple),
        useMaterial3: true,
      ),
      // 🎯 Rutas nombradas para navegación
      routes: {
        '/': (context) => const AuthChecker(),
        '/onboarding': (context) => const OnboardingScreen(),
        '/login': (context) => const LoginScreen(),
        '/home': (context) => const HomeScreen(),
      },
      initialRoute: '/',
    );
  }
}

class AuthChecker extends StatefulWidget {
  const AuthChecker({super.key});

  @override
  State<AuthChecker> createState() => _AuthCheckerState();
}

class _AuthCheckerState extends State<AuthChecker> {
  bool _isFirstLaunch = true;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _checkFirstLaunch();
  }

  Future<void> _checkFirstLaunch() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final hasSeenOnboarding = prefs.getBool('has_seen_onboarding') ?? false;

      setState(() {
        _isFirstLaunch = !hasSeenOnboarding;
        _isLoading = false;
      });

      print('🔍 Primera vez: $_isFirstLaunch');
    } catch (e) {
      print('❌ Error al verificar primera vez: $e');
      setState(() {
        _isFirstLaunch = true;
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    // ⏳ Cargando verificación de primera vez
    if (_isLoading) {
      return const Scaffold(
        backgroundColor: Color(0xFF1E3A8A),
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              CircularProgressIndicator(
                valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
              ),
              SizedBox(height: 16),
              Text(
                'Monitor de Alertas',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      );
    }

    // 🎯 Si es primera vez, mostrar onboarding
    if (_isFirstLaunch) {
      return const OnboardingScreen();
    }

    // 🔐 Si no es primera vez, verificar autenticación
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, snapshot) {
        // ⏳ Cargando estado de autenticación
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            backgroundColor: Color(0xFF1E3A8A),
            body: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CircularProgressIndicator(
                    valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                  ),
                  SizedBox(height: 16),
                  Text(
                    'Verificando sesión...',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                    ),
                  ),
                ],
              ),
            ),
          );
        }

        // ✅ Usuario logueado - ir a HomeScreen
        if (snapshot.hasData) {
          return const HomeScreen();
        }

        // ❌ Usuario no logueado - ir a LoginScreen directamente
        return const LoginScreen();
      },
    );
  }
}

// 🎯 Clase auxiliar para marcar onboarding como completado
class OnboardingHelper {
  static Future<void> markOnboardingAsCompleted() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('has_seen_onboarding', true);
      print('✅ Onboarding marcado como completado');
    } catch (e) {
      print('❌ Error al marcar onboarding: $e');
    }
  }

  static Future<void> resetOnboarding() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('has_seen_onboarding', false);
      print('🔄 Onboarding reseteado');
    } catch (e) {
      print('❌ Error al resetear onboarding: $e');
    }
  }
}