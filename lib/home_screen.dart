import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
//import 'login.dart';
import 'vista_alertas.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _formKey = GlobalKey<FormState>();

  // Controladores de los campos
  final TextEditingController _aliasController = TextEditingController();
  final TextEditingController _ipController = TextEditingController();
  final TextEditingController _portController = TextEditingController();
  final TextEditingController _usernameController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  String _protocol = 'RTSP';

  void _signOut() async {
    try {
      await FirebaseAuth.instance.signOut();
      // 👇 El AuthChecker se encargará del resto
    } catch (e) {
      print('Error al cerrar sesión: $e');
    }
  }

  void _guardarCamara() {
    if (_formKey.currentState!.validate()) {
      // Aquí se enviarán los datos al backend más adelante
      print("Cámara guardada:");
      print("Alias: ${_aliasController.text}");
      print("IP: ${_ipController.text}");
      print("Puerto: ${_portController.text}");
      print("Protocolo: $_protocol");
      print("Usuario: ${_usernameController.text}");
      print("Contraseña: ${_passwordController.text}");
      // Aquí puedes mostrar un snackbar temporal por ahora
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Cámara registrada (próximamente conectada).')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Monitor App'),
        actions: [
          if (user != null)
            IconButton(
              icon: const Icon(Icons.logout),
              onPressed: _signOut,
              tooltip: 'Cerrar sesión',
            ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                user != null
                    ? 'Bienvenido, ${user.displayName ?? 'Usuario'}!'
                    : 'Bienvenido!',
                style: const TextStyle(fontSize: 20),
              ),
              const SizedBox(height: 16),
              const Text(
                'Agregar cámara',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 24),

              // Campos del formulario
              TextFormField(
                controller: _aliasController,
                decoration: const InputDecoration(labelText: 'Nombre o alias'),
                validator: (value) =>
                value!.isEmpty ? 'Este campo es obligatorio' : null,
              ),
              TextFormField(
                controller: _ipController,
                decoration: const InputDecoration(labelText: 'Dirección IP / URL'),
                validator: (value) =>
                value!.isEmpty ? 'Este campo es obligatorio' : null,
              ),
              TextFormField(
                controller: _portController,
                decoration: const InputDecoration(labelText: 'Puerto'),
                keyboardType: TextInputType.number,
                validator: (value) =>
                value!.isEmpty ? 'Este campo es obligatorio' : null,
              ),
              DropdownButtonFormField<String>(
                value: _protocol,
                items: ['RTSP', 'HTTP', 'ONVIF']
                    .map((e) => DropdownMenuItem(value: e, child: Text(e)))
                    .toList(),
                onChanged: (value) => setState(() => _protocol = value!),
                decoration: const InputDecoration(labelText: 'Protocolo'),
              ),
              TextFormField(
                controller: _usernameController,
                decoration: const InputDecoration(labelText: 'Usuario'),
              ),
              TextFormField(
                controller: _passwordController,
                decoration: const InputDecoration(labelText: 'Contraseña'),
                obscureText: true,
              ),
              const SizedBox(height: 24),

              // Botón para guardar cámara
              Center(
                child: ElevatedButton.icon(
                  onPressed: _guardarCamara,
                  icon: const Icon(Icons.save),
                  label: const Text('Guardar cámara'),
                ),
              ),
              const SizedBox(height: 12),

              // Botón para omitir
              Center(
                child: TextButton(
                  onPressed: () {
                    // Aquí puedes navegar a la siguiente pantalla o dejarlo vacío por ahora
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const AlertViewScreen()),
                    );
                  },
                  child: const Text('Omitir por ahora'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
