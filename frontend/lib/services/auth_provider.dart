import 'package:flutter/material.dart';
import '../services/api_service.dart';

class AuthProvider extends ChangeNotifier {
  final ApiService _api = ApiService();

  int? userId;
  String? nombreUsuario;
  String? email;
  String? nombreCompleto;
  bool get isLoggedIn => userId != null;

  String? errorMessage;

  Future<bool> login(String nombreUsuario, String clave) async {
    errorMessage = null;
    try {
      final data = await _api.login(nombreUsuario: nombreUsuario, clave: clave);
      if (data['statusCode'] == 200 && data['usuario'] != null) {
        final u = data['usuario'] as Map<String, dynamic>;
        userId = u['id'] as int;
        this.nombreUsuario = u['nombre_usuario'] as String;
        email = u['email'] as String;
        nombreCompleto = u['nombre_completo'] as String? ?? '';
        notifyListeners();
        return true;
      } else {
        errorMessage = data['error'] ?? 'Error al iniciar sesión';
        notifyListeners();
        return false;
      }
    } catch (e) {
      errorMessage = 'Error de conexión: $e';
      notifyListeners();
      return false;
    }
  }

  Future<bool> registro({
    required String nombreUsuario,
    required String clave,
    required String email,
    String nombreCompleto = '',
  }) async {
    errorMessage = null;
    try {
      final data = await _api.registro(
        nombreUsuario: nombreUsuario,
        clave: clave,
        email: email,
        nombreCompleto: nombreCompleto,
      );
      if (data.containsKey('id')) {
        return true;
      }
      errorMessage = data['error'] ?? 'Error al registrar';
      notifyListeners();
      return false;
    } catch (e) {
      errorMessage = 'Error de conexión: $e';
      notifyListeners();
      return false;
    }
  }

  void logout() {
    userId = null;
    nombreUsuario = null;
    email = null;
    nombreCompleto = null;
    notifyListeners();
  }
}
