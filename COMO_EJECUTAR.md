# Gestor de Contraseñas - R3-A3-S14
**Stack:** Flutter + Django + Python + SQLite + HTTP Requests

---

## Requisitos previos

| Herramienta | Versión mínima | Descarga |
|-------------|---------------|----------|
| Python | 3.10+ | python.org |
| Flutter SDK | 3.19+ | flutter.dev |
| Android Studio / Emulador | cualquiera | developer.android.com |

---

## 1. BACKEND (Django)

### Instalación
```bash
cd backend

# Crear y activar entorno virtual
python -m venv venv

# Windows:
venv\Scripts\activate
# Mac/Linux:
source venv/bin/activate

# Instalar dependencias
pip install -r requirements.txt

# Crear base de datos SQLite y tablas
python manage.py makemigrations api
python manage.py migrate

# (Opcional) Crear categorías por defecto
python - <<'EOF'
import os, django
os.environ['DJANGO_SETTINGS_MODULE'] = 'gestor.settings'
django.setup()
from api.models import Categoria
from datetime import datetime
now = datetime.now().strftime('%Y-%m-%d %H:%M:%S')
for n, d in [
    ('Redes Sociales','Facebook, Instagram, etc.'),
    ('Trabajo','Email, VPN, herramientas'),
    ('Banca','Bancos y finanzas'),
    ('Entretenimiento','Netflix, Spotify'),
    ('Otros','Misceláneos'),
]:
    Categoria.objects.get_or_create(nombre=n, defaults={'descripcion':d,'creado_en':now})
print("Categorías listas")
EOF
```

### Ejecutar servidor
```bash
# Dentro del entorno virtual, dentro de /backend
python manage.py runserver 0.0.0.0:8000
```

El backend queda disponible en: **http://localhost:8000**

---

## 2. FRONTEND (Flutter)

### Configurar URL del backend

Edita `frontend/lib/services/api_service.dart`:

```dart
// Emulador Android (por defecto):
static const String baseUrl = 'http://10.0.2.2:8000';

// Dispositivo físico (usa la IP de tu PC en la misma red):
static const String baseUrl = 'http://192.168.X.X:8000';

// Web o desktop:
static const String baseUrl = 'http://127.0.0.1:8000';
```

### Instalar dependencias y ejecutar
```bash
cd frontend

flutter pub get

# Listar dispositivos disponibles
flutter devices

# Ejecutar en emulador/dispositivo
flutter run

# Ejecutar en Chrome (web)
flutter run -d chrome

# Generar APK de debug
flutter build apk --debug
# El APK queda en: build/app/outputs/flutter-apk/app-debug.apk
```

---

## Endpoints de la API

| Método | Endpoint | Descripción |
|--------|----------|-------------|
| POST | `/registro/` | Crear usuario |
| POST | `/login/` | Autenticar usuario |
| GET | `/contrasenas/` | Listar contraseñas |
| POST | `/contrasenas/` | Guardar contraseña |
| GET | `/contrasenas/<id>/` | Ver contraseña |
| PATCH | `/contrasenas/<id>/` | Editar contraseña |
| DELETE | `/contrasenas/<id>/` | Eliminar contraseña |
| GET | `/generar/` | Generar contraseña segura |
| GET | `/alertas/` | Listar alertas |
| PATCH | `/alertas/<id>/leer/` | Marcar alerta como leída |
| GET | `/historial/` | Historial de acciones |
| GET | `/resumen/` | Estadísticas de seguridad |
| GET | `/categorias/` | Listar categorías |

### Autenticación
Las peticiones autenticadas deben incluir el header:
```
X-User-Id: <id_del_usuario>
```

### Ejemplo con curl
```bash
# Registrar usuario
curl -X POST http://localhost:8000/registro/ \
  -H "Content-Type: application/json" \
  -d '{"nombre_usuario":"juan","clave":"MiClave123!","email":"juan@test.com"}'

# Login
curl -X POST http://localhost:8000/login/ \
  -H "Content-Type: application/json" \
  -d '{"nombre_usuario":"juan","clave":"MiClave123!"}'

# Guardar contraseña (reemplaza X-User-Id con el id obtenido en login)
curl -X POST http://localhost:8000/contrasenas/ \
  -H "Content-Type: application/json" \
  -H "X-User-Id: 1" \
  -d '{"servicio":"GitHub","contrasena":"Abc123!@#","username":"juan"}'

# Listar contraseñas
curl http://localhost:8000/contrasenas/ -H "X-User-Id: 1"

# Editar contraseña
curl -X PATCH http://localhost:8000/contrasenas/1/ \
  -H "Content-Type: application/json" \
  -H "X-User-Id: 1" \
  -d '{"contrasena":"NuevaClave!123"}'

# Eliminar contraseña
curl -X DELETE http://localhost:8000/contrasenas/1/ -H "X-User-Id: 1"

# Generar contraseña segura
curl http://localhost:8000/generar/

# Resumen de seguridad
curl http://localhost:8000/resumen/ -H "X-User-Id: 1"
```

---

## Estructura del proyecto

```
gestor_contrasenas/
├── backend/
│   ├── gestor/
│   │   ├── settings.py       # Config Django + SQLite + CORS
│   │   └── urls.py           # Rutas principales
│   ├── api/
│   │   ├── models.py         # Modelos: Usuario, Contraseña, etc.
│   │   ├── views.py          # Todos los endpoints REST
│   │   ├── urls.py           # Rutas de la API
│   │   └── utils.py          # Cifrado Fernet, bcrypt, generador
│   ├── manage.py
│   └── requirements.txt
│
└── frontend/
    ├── lib/
    │   ├── main.dart                    # Entry point
    │   ├── services/
    │   │   ├── api_service.dart         # Todas las peticiones HTTP
    │   │   └── auth_provider.dart       # Estado de autenticación
    │   └── screens/
    │       ├── login_screen.dart        # Pantalla de login
    │       ├── register_screen.dart     # Pantalla de registro
    │       ├── home_screen.dart         # Dashboard con stats
    │       ├── vault_screen.dart        # CRUD contraseñas
    │       ├── alerts_screen.dart       # Alertas de seguridad
    │       └── history_screen.dart      # Historial de acciones
    └── pubspec.yaml
```

---

## Base de datos (SQLite)

El archivo `gestor_contrasenas.db` se crea automáticamente en `/backend/` al correr las migraciones. Contiene 7 tablas:

- **usuarios** — Cuentas con bcrypt hash
- **contrasenas** — Contraseñas cifradas con Fernet AES
- **categorias** — Clasificación de contraseñas
- **historial_seguridad** — Log de acciones CRUD
- **alertas_seguridad** — Alertas por contraseñas débiles/vencidas
- **intentos_login** — Registro de intentos (bloqueo tras 5 fallos)
- **logs_acceso** — Auditoría de accesos
