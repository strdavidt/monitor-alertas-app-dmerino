import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:firebase_messaging/firebase_messaging.dart';

import 'home_screen.dart';
import 'services/servicio_backend.dart';

class LoginScreen extends StatelessWidget {
  const LoginScreen({super.key});

  Future<UserCredential?> signInWithGoogle(BuildContext context) async {
    try {
      print('🔄 Iniciando proceso de autenticación con Google...');

      final GoogleSignIn googleSignIn = GoogleSignIn();

      // Primero cerrar cualquier sesión previa
      await googleSignIn.signOut();

      print('🔄 Llamando a GoogleSignIn().signIn()...');
      final googleUser = await googleSignIn.signIn();

      if (googleUser == null) {
        print('❌ Usuario canceló el inicio de sesión');
        return null;
      }

      print('✅ Usuario de Google obtenido: ${googleUser.email}');

      print('🔄 Obteniendo credenciales de autenticación...');
      final googleAuth = await googleUser.authentication;

      print('🔄 Creando credencial de Firebase...');
      final credential = GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken: googleAuth.idToken,
      );

      print('🔄 Iniciando sesión en Firebase...');
      final userCredential =
      await FirebaseAuth.instance.signInWithCredential(credential);
      final user = userCredential.user;
      if (user != null) {
        print('✅ Usuario de Firebase autenticado: ${user.email}');

        // 1️⃣ Solicitar permiso
        final settings = await FirebaseMessaging.instance.requestPermission(
          alert: true,
          badge: true,
          sound: true,
        );
        print('Permiso notificaciones: ${settings.authorizationStatus}');

        // 2️⃣ Si el permiso es autorizado, obtener token
        if (settings.authorizationStatus == AuthorizationStatus.authorized ||
            settings.authorizationStatus == AuthorizationStatus.provisional) {
          final fcmToken = await FirebaseMessaging.instance.getToken();
          if (fcmToken != null) {
            await enviarUsuarioAlBackend(
              uid: user.uid,
              nombre: user.displayName ?? '',
              email: user.email ?? '',
              fcmToken: fcmToken,
            );
          }
        } else {
          print('Usuario rechazó permisos de notificaciones');
        }

        print('🔄 Navegando a HomeScreen...');
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => const HomeScreen()),
        );
      }

      return userCredential;
    } catch (e) {
      print('❌ Error detallado al iniciar sesión: $e');
      print('❌ Tipo de error: ${e.runtimeType}');

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error al iniciar sesión: ${e.toString()}'),
          backgroundColor: Colors.red,
          duration: const Duration(seconds: 5),
        ),
      );
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF1E3A8A), // Color azul claro similar a la imagen
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            child: Padding(
              padding: const EdgeInsets.all(24.0),
              child: Container(
                constraints: const BoxConstraints(maxWidth: 400),
                padding: const EdgeInsets.all(32.0),
                decoration: BoxDecoration(
                  color: const Color(0xFF1E3A8A),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: Colors.black87,
                    width: 3,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.1),
                      blurRadius: 10,
                      offset: const Offset(0, 5),
                    ),
                  ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Título principal
                    const Text(
                      'Bienvenido,',
                      style: TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.bold,
                        color: Colors.black87,
                      ),
                    ),
                    const SizedBox(height: 8),

                    // Nombre de la aplicación
                    const Text(
                      'Monitor de Alertas',
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF2E5266),
                      ),
                    ),
                    const SizedBox(height: 12),

                    // Subtítulo
                    const Text(
                      'inicia sesión para continuar',
                      style: TextStyle(
                        fontSize: 16,
                        color: Colors.black54,
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                    const SizedBox(height: 40),

                    // Icono de la aplicación (opcional)
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.black87, width: 2),
                      ),
                      child: const Icon(
                        Icons.warning_amber_rounded,
                        size: 40,
                        color: Color(0xFF2E5266),
                      ),
                    ),
                    const SizedBox(height: 40),

                    // Botón de Google Sign In
                    SizedBox(
                      width: double.infinity,
                      height: 56,
                      child: ElevatedButton(
                        onPressed: () => signInWithGoogle(context),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFFF5F5DC), // Color crema
                          foregroundColor: Colors.black87,
                          elevation: 2,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                            side: const BorderSide(
                              color: Colors.black87,
                              width: 2,
                            ),
                          ),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            // Icono de Google
                            Container(
                              padding: const EdgeInsets.all(8),
                              decoration: const BoxDecoration(
                                color: Colors.white,
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.g_mobiledata,
                                size: 24,
                                color: Colors.red,
                              ),
                            ),
                            const SizedBox(width: 16),
                            const Text(
                              'Continuar con Google',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),

                    // Texto informativo
                    Text(
                      'Al iniciar sesión, aceptas nuestros términos\ny condiciones de uso',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.black.withOpacity(0.6),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}