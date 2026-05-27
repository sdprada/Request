import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../services/api_service.dart';
import '../services/auth_provider.dart';

class VaultScreen extends StatefulWidget {
  const VaultScreen({super.key});

  @override
  State<VaultScreen> createState() => _VaultScreenState();
}

class _VaultScreenState extends State<VaultScreen> {
  final _api = ApiService();
  List<dynamic> _contrasenas = [];
  bool _loading = true;
  String _search = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final uid = context.read<AuthProvider>().userId!;
    try {
      final data = await _api.listarContrasenas(uid);
      setState(() {
        _contrasenas = data;
        _loading = false;
      });
    } catch (e) {
      setState(() => _loading = false);
    }
  }

  List<dynamic> get _filtered {
    if (_search.isEmpty) return _contrasenas;
    return _contrasenas
        .where((c) =>
            c['servicio'].toString().toLowerCase().contains(_search.toLowerCase()) ||
            c['username'].toString().toLowerCase().contains(_search.toLowerCase()))
        .toList();
  }

  Color _nivelColor(String nivel) {
    switch (nivel) {
      case 'FUERTE':
        return const Color(0xFF22C55E);
      case 'MEDIA':
        return const Color(0xFFF59E0B);
      default:
        return const Color(0xFFEF4444);
    }
  }

  void _copyToClipboard(String text, String label) {
    Clipboard.setData(ClipboardData(text: text));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('$label copiado'), duration: const Duration(seconds: 1)),
    );
  }

  Future<void> _eliminar(int id, String servicio) async {
    final uid = context.read<AuthProvider>().userId!;
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: const Color(0xFF1E293B),
        title: const Text('Eliminar', style: TextStyle(color: Colors.white)),
        content: Text('¿Eliminar contraseña de $servicio?',
            style: const TextStyle(color: Colors.white70)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Eliminar', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
    if (confirm == true) {
      await _api.eliminarContrasena(uid, id);
      _load();
    }
  }

  Future<void> _mostrarFormulario({Map<String, dynamic>? contrasena}) async {
    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF1E293B),
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (_) => _ContrasenaForm(
        api: _api,
        userId: context.read<AuthProvider>().userId!,
        contrasena: contrasena,
        onSaved: _load,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: TextField(
            style: const TextStyle(color: Colors.white),
            decoration: InputDecoration(
              hintText: 'Buscar servicio...',
              hintStyle: const TextStyle(color: Colors.white38),
              prefixIcon: const Icon(Icons.search, color: Colors.white38),
              filled: true,
              fillColor: const Color(0xFF1E293B),
              border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
            ),
            onChanged: (v) => setState(() => _search = v),
          ),
        ),
        Expanded(
          child: _loading
              ? const Center(child: CircularProgressIndicator(color: Color(0xFF6366F1)))
              : RefreshIndicator(
                  onRefresh: _load,
                  child: _filtered.isEmpty
                      ? const Center(
                          child: Text('Sin contraseñas guardadas',
                              style: TextStyle(color: Colors.white54)))
                      : ListView.builder(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          itemCount: _filtered.length,
                          itemBuilder: (_, i) {
                            final c = _filtered[i];
                            return _ContrasenaCard(
                              contrasena: c,
                              nivelColor: _nivelColor(c['nivel_seguridad'] ?? 'DEBIL'),
                              onCopy: _copyToClipboard,
                              onEdit: () => _mostrarFormulario(contrasena: c),
                              onDelete: () => _eliminar(c['id'], c['servicio']),
                            );
                          },
                        ),
                ),
        ),
        Padding(
          padding: const EdgeInsets.all(16),
          child: SizedBox(
            width: double.infinity,
            height: 50,
            child: ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF6366F1),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              icon: const Icon(Icons.add, color: Colors.white),
              label: const Text('Nueva Contraseña', style: TextStyle(color: Colors.white)),
              onPressed: () => _mostrarFormulario(),
            ),
          ),
        ),
      ],
    );
  }
}

class _ContrasenaCard extends StatefulWidget {
  final Map<String, dynamic> contrasena;
  final Color nivelColor;
  final Function(String, String) onCopy;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _ContrasenaCard({
    required this.contrasena,
    required this.nivelColor,
    required this.onCopy,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  State<_ContrasenaCard> createState() => _ContrasenaCardState();
}

class _ContrasenaCardState extends State<_ContrasenaCard> {
  bool _showPass = false;

  @override
  Widget build(BuildContext context) {
    final c = widget.contrasena;
    return Card(
      color: const Color(0xFF1E293B),
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  backgroundColor: widget.nivelColor.withOpacity(0.2),
                  child: Text(
                    c['servicio'].toString().substring(0, 1).toUpperCase(),
                    style: TextStyle(color: widget.nivelColor, fontWeight: FontWeight.bold),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(c['servicio'] ?? '',
                          style: const TextStyle(
                              color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
                      if (c['username']?.isNotEmpty == true)
                        Text(c['username'], style: const TextStyle(color: Colors.white54)),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: widget.nivelColor.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(c['nivel_seguridad'] ?? '',
                      style: TextStyle(color: widget.nivelColor, fontSize: 11)),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: Text(
                    _showPass ? (c['contrasena'] ?? '') : '••••••••••••',
                    style: const TextStyle(
                        color: Colors.white70, fontFamily: 'monospace', fontSize: 14),
                  ),
                ),
                IconButton(
                  icon: Icon(_showPass ? Icons.visibility_off : Icons.visibility,
                      color: Colors.white38, size: 20),
                  onPressed: () => setState(() => _showPass = !_showPass),
                ),
                IconButton(
                  icon: const Icon(Icons.copy, color: Colors.white38, size: 20),
                  onPressed: () => widget.onCopy(c['contrasena'] ?? '', 'Contraseña'),
                ),
              ],
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton.icon(
                  icon: const Icon(Icons.edit, size: 16),
                  label: const Text('Editar'),
                  style: TextButton.styleFrom(foregroundColor: const Color(0xFF6366F1)),
                  onPressed: widget.onEdit,
                ),
                TextButton.icon(
                  icon: const Icon(Icons.delete, size: 16),
                  label: const Text('Eliminar'),
                  style: TextButton.styleFrom(foregroundColor: Colors.red),
                  onPressed: widget.onDelete,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _ContrasenaForm extends StatefulWidget {
  final ApiService api;
  final int userId;
  final Map<String, dynamic>? contrasena;
  final VoidCallback onSaved;

  const _ContrasenaForm({
    required this.api,
    required this.userId,
    this.contrasena,
    required this.onSaved,
  });

  @override
  State<_ContrasenaForm> createState() => _ContrasenaFormState();
}

class _ContrasenaFormState extends State<_ContrasenaForm> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _servicioCtrl;
  late final TextEditingController _userCtrl;
  late final TextEditingController _passCtrl;
  late final TextEditingController _urlCtrl;
  late final TextEditingController _notasCtrl;
  bool _loading = false;
  bool _obscure = true;

  @override
  void initState() {
    super.initState();
    final c = widget.contrasena;
    _servicioCtrl = TextEditingController(text: c?['servicio'] ?? '');
    _userCtrl = TextEditingController(text: c?['username'] ?? '');
    _passCtrl = TextEditingController(text: c?['contrasena'] ?? '');
    _urlCtrl = TextEditingController(text: c?['url'] ?? '');
    _notasCtrl = TextEditingController(text: c?['notas'] ?? '');
  }

  @override
  void dispose() {
    _servicioCtrl.dispose();
    _userCtrl.dispose();
    _passCtrl.dispose();
    _urlCtrl.dispose();
    _notasCtrl.dispose();
    super.dispose();
  }

  Future<void> _generar() async {
    final data = await widget.api.generarContrasena();
    setState(() => _passCtrl.text = data['contrasena'] ?? '');
  }

  Future<void> _guardar() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _loading = true);
    try {
      if (widget.contrasena != null) {
        await widget.api.editarContrasena(widget.userId, widget.contrasena!['id'], {
          'servicio': _servicioCtrl.text,
          'contrasena': _passCtrl.text,
          'username': _userCtrl.text,
          'url': _urlCtrl.text,
          'notas': _notasCtrl.text,
        });
      } else {
        await widget.api.guardarContrasena(
          widget.userId,
          servicio: _servicioCtrl.text,
          contrasena: _passCtrl.text,
          username: _userCtrl.text,
          url: _urlCtrl.text,
          notas: _notasCtrl.text,
        );
      }
      widget.onSaved();
      if (mounted) Navigator.pop(context);
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
      );
    }
    setState(() => _loading = false);
  }

  Widget _field(TextEditingController ctrl, String label, IconData icon,
      {bool obscure = false, Widget? suffix, String? Function(String?)? validator}) {
    return TextFormField(
      controller: ctrl,
      obscureText: obscure,
      style: const TextStyle(color: Colors.white),
      validator: validator,
      decoration: InputDecoration(
        labelText: label,
        labelStyle: const TextStyle(color: Colors.white54),
        prefixIcon: Icon(icon, color: Colors.white54),
        suffixIcon: suffix,
        filled: true,
        fillColor: const Color(0xFF0F172A),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
        focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: const BorderSide(color: Color(0xFF6366F1))),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        left: 20, right: 20, top: 20,
        bottom: MediaQuery.of(context).viewInsets.bottom + 20,
      ),
      child: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                widget.contrasena == null ? 'Nueva Contraseña' : 'Editar Contraseña',
                style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 20),
              _field(_servicioCtrl, 'Servicio / App', Icons.web,
                  validator: (v) => v!.isEmpty ? 'Requerido' : null),
              const SizedBox(height: 12),
              _field(_userCtrl, 'Usuario', Icons.person_outline),
              const SizedBox(height: 12),
              _field(
                _passCtrl, 'Contraseña', Icons.lock_outline,
                obscure: _obscure,
                suffix: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      icon: Icon(_obscure ? Icons.visibility : Icons.visibility_off,
                          color: Colors.white38),
                      onPressed: () => setState(() => _obscure = !_obscure),
                    ),
                    IconButton(
                      icon: const Icon(Icons.auto_fix_high, color: Color(0xFF6366F1)),
                      onPressed: _generar,
                      tooltip: 'Generar',
                    ),
                  ],
                ),
                validator: (v) => v!.isEmpty ? 'Requerido' : null,
              ),
              const SizedBox(height: 12),
              _field(_urlCtrl, 'URL (opcional)', Icons.link),
              const SizedBox(height: 12),
              _field(_notasCtrl, 'Notas (opcional)', Icons.note_outlined),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF6366F1),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                  onPressed: _loading ? null : _guardar,
                  child: _loading
                      ? const CircularProgressIndicator(color: Colors.white)
                      : Text(widget.contrasena == null ? 'Guardar' : 'Actualizar',
                          style: const TextStyle(color: Colors.white, fontSize: 16)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
