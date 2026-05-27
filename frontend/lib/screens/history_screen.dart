import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/api_service.dart';
import '../services/auth_provider.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  final _api = ApiService();
  List<dynamic> _historial = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final uid = context.read<AuthProvider>().userId!;
    try {
      final data = await _api.historial(uid);
      setState(() {
        _historial = data;
        _loading = false;
      });
    } catch (_) {
      setState(() => _loading = false);
    }
  }

  IconData _accionIcon(String accion) {
    switch (accion) {
      case 'CREADA': return Icons.add_circle_outline;
      case 'EDITADA': return Icons.edit_outlined;
      case 'ELIMINADA': return Icons.delete_outline;
      case 'LOGIN': return Icons.login;
      case 'REGISTRO': return Icons.person_add_outlined;
      default: return Icons.history;
    }
  }

  Color _accionColor(String accion) {
    switch (accion) {
      case 'CREADA': return const Color(0xFF22C55E);
      case 'EDITADA': return const Color(0xFF6366F1);
      case 'ELIMINADA': return const Color(0xFFEF4444);
      case 'LOGIN': return const Color(0xFF3B82F6);
      default: return Colors.white54;
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Center(child: CircularProgressIndicator(color: Color(0xFF6366F1)));
    }
    if (_historial.isEmpty) {
      return const Center(
        child: Text('Sin historial', style: TextStyle(color: Colors.white54)),
      );
    }
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: _historial.length,
        itemBuilder: (_, i) {
          final h = _historial[i];
          final accion = h['accion'] ?? '';
          final color = _accionColor(accion);
          return Card(
            color: const Color(0xFF1E293B),
            margin: const EdgeInsets.only(bottom: 8),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            child: ListTile(
              leading: CircleAvatar(
                backgroundColor: color.withOpacity(0.2),
                child: Icon(_accionIcon(accion), color: color, size: 20),
              ),
              title: Text(accion, style: TextStyle(color: color, fontWeight: FontWeight.bold)),
              subtitle: Text(h['detalle'] ?? '', style: const TextStyle(color: Colors.white54)),
              trailing: Text(
                (h['fecha'] ?? '').toString().substring(0, 10),
                style: const TextStyle(color: Colors.white38, fontSize: 12),
              ),
            ),
          );
        },
      ),
    );
  }
}
