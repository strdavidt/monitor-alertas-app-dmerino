import 'package:shared_preferences/shared_preferences.dart';

class AlertStorage {
  static final AlertStorage _instance = AlertStorage._internal();
  factory AlertStorage() => _instance;
  AlertStorage._internal();

  List<String> _alertas = [];

  Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    _alertas = prefs.getStringList('alertas') ?? [];
  }

  Future<void> agregarAlerta(String alerta) async {
    _alertas.insert(0, alerta);
    if (_alertas.length > 5) {
      _alertas = _alertas.sublist(0, 5);
    }
    final prefs = await SharedPreferences.getInstance();
    prefs.setStringList('alertas', _alertas);
  }

  List<String> get alertas => List.unmodifiable(_alertas);

  Future<void> limpiarAlertas() async {
    _alertas.clear();
    final prefs = await SharedPreferences.getInstance();
    prefs.remove('alertas');
  }
}
