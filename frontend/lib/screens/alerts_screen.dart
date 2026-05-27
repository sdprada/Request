import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/api_service.dart';
import '../services/auth_provider.dart';

class AlertsScreen extends StatefulWidget {
  const AlertsScreen({super.key});

  @override
  State<AlertsScreen> createState() => _AlertsScreenState();
}

class _AlertsScreenState extends State<AlertsScreen> {
  final _api = ApiService();
  List<dynamic> _alertas = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final uid = context.read<AuthProvider>().userId!;
    try {
      final data = await _api.alertas(uid);
      setState(() {
        _alertas = data;
        _loading = false;
      });
    } catch (_) {
      setState(() => _loading = false);
    }
  }

  Future<void> _marcarLeida(int id) async {
    final uid = context.read<AuthProvider>().userId!;
    await _api.marcarAlertaLeida(uid, id);
    _load();
  }

  Color _tipoColor(String tipo) {
    if (tipo.contains('DEBIL')) return const Color(0xFFEF4444);
    if (tipo.contains('VENCID')) return const Color(0xFFF59E0B);
    return const Color(0xFF6366F1);
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Center(child: CircularProgressIndicator(color: Color(0xFF6366F1)));
    }
    if (_alertas.isEmpty) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.check_circle_outline, color: Color(0xFF22C55E), size: 64),
            SizedBox(height: 12),
            Text('Sin alertas pendientes', style: TextStyle(color: Colors.white54, fontSize: 16)),
          ],
        ),
      );
    }
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: _alertas.length,
        itemBuilder: (_, i) {
          final a = _alertas[i];
          final leida = a['leida'] as bool;
          final color = _tipoColor(a['tipo'] ?? '');
          return Card(
            color: const Color(0xFF1E293B),
            margin: const EdgeInsets.only(bottom: 12),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            child: ListTile(
              leading: CircleAvatar(
                backgroundColor: color.withOpacity(0.2),
                child: Icon(
                  leida ? Icons.notifications_none : Icons.notifications_active,
                  color: color,
                ),
              ),
              title: Text(a['mensaje'] ?? '',
                  style: TextStyle(
                      color: leida ? Colors.white54 : Colors.white,
                      fontWeight: leida ? FontWeight.normal : FontWeight.bold)),
              subtitle: Text(a['fecha'] ?? '', style: const TextStyle(color: Colors.white38)),
              trailing: !leida
                  ? IconButton(
                      icon: const Icon(Icons.check, color: Color(0xFF22C55E)),
                      onPressed: () => _marcarLeida(a['id']),
                    )
                  : null,
            ),
          );
        },
      ),
    );
  }
}
