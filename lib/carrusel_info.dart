import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:shared_preferences/shared_preferences.dart';
//import 'home_screen.dart';
import 'services/servicio_backend.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final PageController _pageController = PageController();
  int _currentPage = 0;
  bool _isLoading = false;

  Future<void> _markOnboardingCompleted() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('has_seen_onboarding', true);
      print('✅ Onboarding completado');
    } catch (e) {
      print('❌ Error al marcar onboarding: $e');
    }
  }
  // Método para manejar tareas después de la autenticación
  void _handlePostAuthenticationTasks(User user) async {
    try {
      // 1️⃣ Solicitar permiso de notificaciones
      print('🔄 Solicitando permisos de notificaciones...');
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
          print('🔄 Enviando usuario al backend...');
          await enviarUsuarioAlBackend(
            uid: user.uid,
            nombre: user.displayName ?? '',
            email: user.email ?? '',
            fcmToken: fcmToken,
          );
          print('✅ Usuario enviado al backend correctamente');
        }
      } else {
        print('Usuario rechazó permisos de notificaciones');
      }
    } catch (backendError) {
      print('⚠️ Error al enviar datos al backend: $backendError');
    }
  }

  Future<UserCredential?> signInWithGoogle(BuildContext context) async {
    if (_isLoading) return null;

    setState(() {
      _isLoading = true;
    });

    try {
      print('🔄 Iniciando proceso de autenticación con Google...');

      final GoogleSignIn googleSignIn = GoogleSignIn();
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

      if (googleAuth.accessToken == null || googleAuth.idToken == null) {
        print('❌ Error: No se pudieron obtener los tokens de autenticación');
        throw Exception('No se pudieron obtener los tokens de Google');
      }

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

        // NAVEGACIÓN INMEDIATA
        print('🔄 Iniciando navegación inmediata...');
        if (context.mounted) {
          Navigator.pushReplacementNamed(context, '/home');
          print('✅ Navegación inmediata ejecutada');
        }

        // El resto del código se ejecuta en paralelo
        _handlePostAuthenticationTasks(user);
      } else {
        print('❌ Error: Usuario de Firebase es null después de la autenticación');
        throw Exception('No se pudo autenticar el usuario en Firebase');
      }

      return userCredential;
    } catch (e) {
      print('❌ Error detallado al iniciar sesión: $e');
      print('❌ Tipo de error: ${e.runtimeType}');
      print('❌ Stack trace: ${StackTrace.current}');

      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error al iniciar sesión: ${e.toString()}'),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 5),
            action: SnackBarAction(
              label: 'Reintentar',
              textColor: Colors.white,
              onPressed: () => signInWithGoogle(context),
            ),
          ),
        );
      }
      return null;
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  void _nextPage() {
    if (_currentPage < 2) {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
    }
  }

  void _skipToLogin() {
    _markOnboardingCompleted(); // Marcar como completado al omitir
    _pageController.animateToPage(
      2,
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeInOut,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        children: [
          Expanded(
            child: PageView(
              controller: _pageController,
              onPageChanged: (index) {
                setState(() {
                  _currentPage = index;
                });
              },
              children: [
                // Primera pantalla - Cuidado familiar
                _buildFirstScreen(),
                // Segunda pantalla - (Esperando la imagen)
                _buildSecondScreen(),
                // Tercera pantalla - Login
                _buildLoginScreen(),
              ],
            ),
          ),
          // Indicadores y botones de navegación
          if (_currentPage < 2) _buildNavigationControls(),
        ],
      ),
    );
  }

  Widget _buildFirstScreen() {
    return Container(
      width: double.infinity,
      height: double.infinity,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFF1E3A8A), // Azul oscuro
            Color(0xFF3B82F6), // Azul medio
          ],
        ),
      ),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(32.0),
          child: Column(
            children: [
              const Spacer(flex: 1),
              // Ilustración de familia
              Container(
                height: 280,
                width: double.infinity,
                padding: const EdgeInsets.all(24),
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    // Ilustración de la familia
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        // Abuelo
                        _buildFamilyMember(
                          height: 70,
                          color: const Color(0xFF8B5CF6), // Morado
                          child: const Icon(Icons.elderly, color: Colors.white, size: 30),
                        ),
                        const SizedBox(width: 8),
                        // Niña
                        _buildFamilyMember(
                          height: 50,
                          color: const Color(0xFFF59E0B), // Amarillo
                          child: const Icon(Icons.child_care, color: Colors.white, size: 25),
                        ),
                        const SizedBox(width: 8),
                        // Abuela
                        _buildFamilyMember(
                          height: 65,
                          color: const Color(0xFF10B981), // Verde
                          child: const Icon(Icons.elderly_woman, color: Colors.white, size: 28),
                        ),
                        const SizedBox(width: 8),
                        // Padre con niño
                      ],
                    ),
                  ],
                ),
              ),
              const Spacer(flex: 1),
              // Texto principal
              const Text(
                'TE AYUDAMOS\nA CUIDAR A\nQUIENES MAS\nAMAS!!',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 32,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                  height: 1.2,
                  letterSpacing: 1.5,
                ),
              ),
              const Spacer(flex: 2),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFamilyMember({
    required double height,
    required Color color,
    required Widget child,
  }) {
    return Container(
      width: height * 0.8,
      height: height,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(height * 0.3),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.2),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: child,
    );
  }

  Widget _buildSecondScreen() {
    return Container(
      width: double.infinity,
      height: double.infinity,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFF1E3A8A), // Azul oscuro
            Color(0xFF3B82F6), // Azul medio
          ],
        ),
      ),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(32.0),
          child: Column(
            children: [
              const Spacer(flex: 1),

              // Título principal
              const Text(
                'SOLO DEBES SEGUIR 3\nSIMPLES PASOS:',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                  height: 1.2,
                ),
              ),

              const SizedBox(height: 48),

              // Lista de pasos
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildStep(
                    number: '1',
                    text: 'INICIAS SESION',
                  ),

                  const SizedBox(height: 32),

                  _buildStep(
                    number: '2',
                    text: 'RELLENAS LOS CAMPOS\nCON LOS DATOS DE TUS\nCAMARAS',
                  ),

                  const SizedBox(height: 32),

                  _buildStep(
                    number: '3',
                    text: 'LISTO',
                  ),
                ],
              ),

              const Spacer(flex: 2),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStep({required String number, required String text}) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Número del paso
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Center(
            child: Text(
              number,
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: Color(0xFF1E3A8A),
              ),
            ),
          ),
        ),

        const SizedBox(width: 16),

        // Texto del paso
        Expanded(
          child: Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(
              text,
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: Colors.white,
                height: 1.3,
              ),
            ),
          ),
        ),
      ],
    );
  }


  Widget _buildLoginScreen() {
    return Container(
      decoration: const BoxDecoration(
        color: Color(0xFF3B82F6),
      ),
      child: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            child: Padding(
              padding: const EdgeInsets.all(24.0),
              child: Container(
                constraints: const BoxConstraints(maxWidth: 400),
                padding: const EdgeInsets.all(32.0),
                decoration: BoxDecoration(
                  color: const Color(0xFFB8D4E3),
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
                    const Text(
                      'Bienvenido,',
                      style: TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.bold,
                        color: Colors.black87,
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Monitor de Alertas',
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF2E5266),
                      ),
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'inicia sesión para continuar',
                      style: TextStyle(
                        fontSize: 16,
                        color: Colors.black54,
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                    const SizedBox(height: 40),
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
                    SizedBox(
                      width: double.infinity,
                      height: 56,
                      child: ElevatedButton(
                        onPressed: _isLoading ? null : () {
                          print('🔘 Botón presionado - iniciando autenticación...');
                          signInWithGoogle(context);
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: _isLoading ? Colors.grey[300] : const Color(0xFFF5F5DC),
                          foregroundColor: _isLoading ? Colors.grey[600] : Colors.black87,
                          elevation: 2,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                            side: const BorderSide(
                              color: Colors.black87,
                              width: 2,
                            ),
                          ),
                        ),
                        child: _isLoading
                            ? const Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                valueColor: AlwaysStoppedAnimation<Color>(Colors.grey),
                              ),
                            ),
                            SizedBox(width: 12),
                            Text(
                              'Iniciando sesión...',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        )
                            : Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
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

  Widget _buildNavigationControls() {
    return Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          children: [
            // Indicadores de página
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(3, (index) {
                return Container(
                  margin: const EdgeInsets.symmetric(horizontal: 4),
                  height: 8,
                  width: _currentPage == index ? 24 : 8,
                  decoration: BoxDecoration(
                    color: _currentPage == index
                        ? Colors.white
                        : Colors.white.withOpacity(0.4),
                    borderRadius: BorderRadius.circular(4),
                  ),
                );
              }),
            ),
            const SizedBox(height: 24),
            // Botones de navegación
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                TextButton(
                  onPressed: _skipToLogin,
                  child: const Text(
                    'Omitir',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                    ),
                  ),
                ),
                ElevatedButton(
                  onPressed: _nextPage,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.white,
                    foregroundColor: const Color(0xFF1E3A8A),
                    padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(25),
                    ),
                  ),
                  child: const Text(
                    'Siguiente',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      );
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }
}