#!/bin/bash
# ══════════════════════════════════════════════════════════
#  Gestor de Contraseñas - Script de instalación y ejecución
#  Stack: Flutter + Django + Python + SQLite
# ══════════════════════════════════════════════════════════

set -e

echo "╔══════════════════════════════════════╗"
echo "║   Gestor de Contraseñas - Setup      ║"
echo "╚══════════════════════════════════════╝"

# ── BACKEND ────────────────────────────────────────────────
echo ""
echo "▶ Configurando Backend (Django)..."

cd backend

# Crear entorno virtual
python3 -m venv venv
source venv/bin/activate

# Instalar dependencias
pip install -r requirements.txt

# Aplicar migraciones (crea gestor_contrasenas.db)
python manage.py makemigrations api
python manage.py migrate

# Crear categorías por defecto
python - <<'PYEOF'
import os, django
os.environ['DJANGO_SETTINGS_MODULE'] = 'gestor.settings'
django.setup()
from api.models import Categoria
from datetime import datetime
now = datetime.now().strftime('%Y-%m-%d %H:%M:%S')
cats = [
    ('Redes Sociales', 'Facebook, Instagram, Twitter, etc.'),
    ('Trabajo', 'Email corporativo, VPN, herramientas'),
    ('Banca', 'Bancos y finanzas personales'),
    ('Entretenimiento', 'Netflix, Spotify, juegos'),
    ('Compras', 'Amazon, eBay, tiendas online'),
    ('Educación', 'Plataformas educativas'),
    ('Otros', 'Misceláneos'),
]
for nombre, desc in cats:
    Categoria.objects.get_or_create(nombre=nombre, defaults={'descripcion': desc, 'creado_en': now})
print("✓ Categorías creadas")
PYEOF

echo "✓ Backend listo"
deactivate
cd ..

echo ""
echo "╔══════════════════════════════════════╗"
echo "║  ✅ Setup completado                  ║"
echo "╚══════════════════════════════════════╝"
echo ""
echo "Para ejecutar el proyecto:"
echo ""
echo "  BACKEND  → ver COMO_EJECUTAR.md"
echo "  FRONTEND → ver COMO_EJECUTAR.md"
