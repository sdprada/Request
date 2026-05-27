import 'dart:convert';
import 'package:http/http.dart' as http;

class ApiService {
  // Cambia esta URL a la IP de tu máquina si corres en dispositivo físico
  static const String baseUrl = 'http://10.0.2.2:8000'; // emulador Android
  // static const String baseUrl = 'http://127.0.0.1:8000'; // web / desktop

  final Map<String, String> _headers = {'Content-Type': 'application/json'};

  Map<String, String> _authHeaders(int userId) => {
        ..._headers,
        'X-User-Id': userId.toString(),
      };

  // ── Registro ──────────────────────────────────────────────────────────────
  Future<Map<String, dynamic>> registro({
    required String nombreUsuario,
    required String clave,
    required String email,
    String nombreCompleto = '',
  }) async {
    final res = await http.post(
      Uri.parse('$baseUrl/registro/'),
      headers: _headers,
      body: jsonEncode({
        'nombre_usuario': nombreUsuario,
        'clave': clave,
        'email': email,
        'nombre_completo': nombreCompleto,
      }),
    );
    return jsonDecode(res.body) as Map<String, dynamic>;
  }

  // ── Login ─────────────────────────────────────────────────────────────────
  Future<Map<String, dynamic>> login({
    required String nombreUsuario,
    required String clave,
  }) async {
    final res = await http.post(
      Uri.parse('$baseUrl/login/'),
      headers: _headers,
      body: jsonEncode({'nombre_usuario': nombreUsuario, 'clave': clave}),
    );
    final data = jsonDecode(res.body) as Map<String, dynamic>;
    data['statusCode'] = res.statusCode;
    return data;
  }

  // ── Contraseñas ───────────────────────────────────────────────────────────
  Future<List<dynamic>> listarContrasenas(int userId) async {
    final res = await http.get(
      Uri.parse('$baseUrl/contrasenas/'),
      headers: _authHeaders(userId),
    );
    return jsonDecode(res.body) as List<dynamic>;
  }

  Future<Map<String, dynamic>> guardarContrasena(
    int userId, {
    required String servicio,
    required String contrasena,
    String username = '',
    String url = '',
    String notas = '',
    String categoria = '',
    String fechaExpiracion = '',
    bool esGenerada = false,
  }) async {
    final res = await http.post(
      Uri.parse('$baseUrl/contrasenas/'),
      headers: _authHeaders(userId),
      body: jsonEncode({
        'servicio': servicio,
        'contrasena': contrasena,
        'username': username,
        'url': url,
        'notas': notas,
        'categoria': categoria,
        'fecha_expiracion': fechaExpiracion,
        'es_generada': esGenerada,
      }),
    );
    final data = jsonDecode(res.body) as Map<String, dynamic>;
    data['statusCode'] = res.statusCode;
    return data;
  }

  Future<Map<String, dynamic>> editarContrasena(
    int userId,
    int id,
    Map<String, dynamic> cambios,
  ) async {
    final res = await http.patch(
      Uri.parse('$baseUrl/contrasenas/$id/'),
      headers: _authHeaders(userId),
      body: jsonEncode(cambios),
    );
    final data = jsonDecode(res.body) as Map<String, dynamic>;
    data['statusCode'] = res.statusCode;
    return data;
  }

  Future<Map<String, dynamic>> eliminarContrasena(int userId, int id) async {
    final res = await http.delete(
      Uri.parse('$baseUrl/contrasenas/$id/'),
      headers: _authHeaders(userId),
    );
    final data = jsonDecode(res.body) as Map<String, dynamic>;
    data['statusCode'] = res.statusCode;
    return data;
  }

  // ── Generar contraseña ────────────────────────────────────────────────────
  Future<Map<String, dynamic>> generarContrasena({int longitud = 16}) async {
    final res = await http.get(
      Uri.parse('$baseUrl/generar/?longitud=$longitud'),
      headers: _headers,
    );
    return jsonDecode(res.body) as Map<String, dynamic>;
  }

  // ── Resumen ───────────────────────────────────────────────────────────────
  Future<Map<String, dynamic>> resumen(int userId) async {
    final res = await http.get(
      Uri.parse('$baseUrl/resumen/'),
      headers: _authHeaders(userId),
    );
    return jsonDecode(res.body) as Map<String, dynamic>;
  }

  // ── Alertas ───────────────────────────────────────────────────────────────
  Future<List<dynamic>> alertas(int userId) async {
    final res = await http.get(
      Uri.parse('$baseUrl/alertas/'),
      headers: _authHeaders(userId),
    );
    return jsonDecode(res.body) as List<dynamic>;
  }

  Future<void> marcarAlertaLeida(int userId, int alertaId) async {
    await http.patch(
      Uri.parse('$baseUrl/alertas/$alertaId/leer/'),
      headers: _authHeaders(userId),
    );
  }

  // ── Historial ─────────────────────────────────────────────────────────────
  Future<List<dynamic>> historial(int userId) async {
    final res = await http.get(
      Uri.parse('$baseUrl/historial/'),
      headers: _authHeaders(userId),
    );
    return jsonDecode(res.body) as List<dynamic>;
  }

  // ── Categorías ────────────────────────────────────────────────────────────
  Future<List<dynamic>> categorias() async {
    final res = await http.get(
      Uri.parse('$baseUrl/categorias/'),
      headers: _headers,
    );
    return jsonDecode(res.body) as List<dynamic>;
  }
}
