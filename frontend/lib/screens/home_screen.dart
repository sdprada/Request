import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/auth_provider.dart';
import '../services/api_service.dart';
import 'vault_screen.dart';
import 'alerts_screen.dart';
import 'history_screen.dart';
import 'login_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _api = ApiService();
  Map<String, dynamic>? _resumen;
  bool _loading = true;
  int _tab = 0;

  @override
  void initState() {
    super.initState();
    _loadResumen();
  }

  Future<void> _loadResumen() async {
    final uid = context.read<AuthProvider>().userId!;
    try {
      final data = await _api.resumen(uid);
      setState(() {
        _resumen = data;
        _loading = false;
      });
    } catch (_) {
      setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final screens = [
      _DashboardTab(resumen: _resumen, loading: _loading, onRefresh: _loadResumen),
      VaultScreen(),
      AlertsScreen(),
      HistoryScreen(),
    ];

    return Scaffold(
      backgroundColor: const Color(0xFF0F172A),
      appBar: AppBar(
        backgroundColor: const Color(0xFF1E293B),
        title: Text(
          _tab == 0
              ? 'Hola, ${auth.nombreUsuario ?? ''}'
              : ['Inicio', 'Bóveda', 'Alertas', 'Historial'][_tab],
          style: const TextStyle(color: Colors.white),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout, color: Colors.white54),
            onPressed: () {
              auth.logout();
              Navigator.pushReplacement(
                context,
                MaterialPageRoute(builder: (_) => const LoginScreen()),
              );
            },
          ),
        ],
      ),
      body: screens[_tab],
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _tab,
        onTap: (i) => setState(() => _tab = i),
        backgroundColor: const Color(0xFF1E293B),
        selectedItemColor: const Color(0xFF6366F1),
        unselectedItemColor: Colors.white38,
        type: BottomNavigationBarType.fixed,
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.dashboard_outlined), label: 'Inicio'),
          BottomNavigationBarItem(icon: Icon(Icons.lock_outlined), label: 'Bóveda'),
          BottomNavigationBarItem(icon: Icon(Icons.notifications_outlined), label: 'Alertas'),
          BottomNavigationBarItem(icon: Icon(Icons.history), label: 'Historial'),
        ],
      ),
    );
  }
}

class _DashboardTab extends StatelessWidget {
  final Map<String, dynamic>? resumen;
  final bool loading;
  final VoidCallback onRefresh;

  const _DashboardTab({
    required this.resumen,
    required this.loading,
    required this.onRefresh,
  });

  @override
  Widget build(BuildContext context) {
    if (loading) {
      return const Center(child: CircularProgressIndicator(color: Color(0xFF6366F1)));
    }
    if (resumen == null) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.error_outline, color: Colors.red, size: 48),
            const SizedBox(height: 12),
            const Text('Error cargando datos', style: TextStyle(color: Colors.white54)),
            const SizedBox(height: 12),
            ElevatedButton(onPressed: onRefresh, child: const Text('Reintentar')),
          ],
        ),
      );
    }

    final total = resumen!['total_contrasenas'] ?? 0;
    final fuertes = resumen!['fuertes'] ?? 0;
    final medias = resumen!['medias'] ?? 0;
    final debiles = resumen!['debiles'] ?? 0;
    final alertas = resumen!['alertas_no_leidas'] ?? 0;
    final puntuacion = (resumen!['puntuacion_seguridad'] ?? 0.0).toDouble();

    return RefreshIndicator(
      onRefresh: () async => onRefresh(),
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          // Puntuación de seguridad
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF6366F1), Color(0xFF8B5CF6)],
              ),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              children: [
                const Text('Puntuación de Seguridad',
                    style: TextStyle(color: Colors.white70, fontSize: 14)),
                const SizedBox(height: 8),
                Text(
                  '${puntuacion.toStringAsFixed(0)}%',
                  style: const TextStyle(
                      color: Colors.white, fontSize: 48, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                LinearProgressIndicator(
                  value: puntuacion / 100,
                  backgroundColor: Colors.white30,
                  color: Colors.white,
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          // Stats grid
          GridView.count(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisCount: 2,
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            childAspectRatio: 1.4,
            children: [
              _StatCard('Total', total.toString(), Icons.password, const Color(0xFF3B82F6)),
              _StatCard('Fuertes', fuertes.toString(), Icons.shield, const Color(0xFF22C55E)),
              _StatCard('Medias', medias.toString(), Icons.shield_outlined, const Color(0xFFF59E0B)),
              _StatCard('Débiles', debiles.toString(), Icons.warning_outlined, const Color(0xFFEF4444)),
            ],
          ),
          const SizedBox(height: 16),
          if (alertas > 0)
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xFF7F1D1D),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  const Icon(Icons.notifications_active, color: Color(0xFFFC8181)),
                  const SizedBox(width: 12),
                  Text(
                    'Tienes $alertas alerta${alertas > 1 ? 's' : ''} sin leer',
                    style: const TextStyle(color: Color(0xFFFC8181), fontWeight: FontWeight.bold),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color color;

  const _StatCard(this.label, this.value, this.icon, this.color);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF1E293B),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, color: color, size: 28),
          const SizedBox(height: 8),
          Text(value,
              style: TextStyle(color: color, fontSize: 24, fontWeight: FontWeight.bold)),
          Text(label, style: const TextStyle(color: Colors.white54, fontSize: 12)),
        ],
      ),
    );
  }
}
