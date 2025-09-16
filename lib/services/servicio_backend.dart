import 'dart:convert';
import 'package:http/http.dart' as http;

Future<void> enviarUsuarioAlBackend({
  required String uid,
  required String nombre,
  required String email,
  required String fcmToken,
}) async {
  const url = 'http://192.168.1.26:8000/registrar_usuario/'; // <-- cambia esta URL

  final respuesta = await http.post(
    Uri.parse(url),
    headers: {'Content-Type': 'application/json'},
    body: jsonEncode({
      'uid': uid,
      'nombre': nombre,
      'correo': email,
      'token_fcm': fcmToken,
    }),
  );

  if (respuesta.statusCode == 200) {
    print('✅ Usuario registrado exitosamente en el backend');
  } else {
    print('❌ Error al registrar usuario: ${respuesta.statusCode}');
    print(respuesta.body);
  }
}
