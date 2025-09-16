import 'package:flutter/material.dart';
import 'almacenar_alertas.dart';

class AlertViewScreen extends StatefulWidget {
  const AlertViewScreen({super.key});

  @override
  State<AlertViewScreen> createState() => _AlertViewScreenState();
}

class _AlertViewScreenState extends State<AlertViewScreen> {
  @override
  Widget build(BuildContext context) {
    final alertas = AlertStorage().alertas;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Vista de Alertas'),
        actions: [
          IconButton(
            icon: const Icon(Icons.delete),
            onPressed: () {
              setState(() {
                AlertStorage().limpiarAlertas();
              });
            },
          ),
        ],
      ),
      body: alertas.isEmpty
          ? const Center(
        child: Text('No hay alertas recientes'),
      )
          : ListView.builder(
        itemCount: alertas.length,
        itemBuilder: (context, index) {
          return ListTile(
            leading: const Icon(Icons.notification_important),
            title: Text(alertas[index]),
          );
        },
      ),
    );
  }
}
