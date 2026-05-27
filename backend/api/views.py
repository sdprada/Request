from datetime import datetime, timedelta
from rest_framework.decorators import api_view
from rest_framework.response import Response
from rest_framework import status

from .models import (
    Usuario, Contrasena, Categoria,
    HistorialSeguridad, AlertaSeguridad, IntentoLogin, LogAcceso,
)
from .utils import (
    cifrar, descifrar, hash_clave, verificar_clave,
    generar_contrasena, analizar_seguridad, validar_email,
)

NOW = lambda: datetime.now().strftime('%Y-%m-%d %H:%M:%S')

# ── helpers ────────────────────────────────────────────────────────────────────

def _get_user(request):
    uid = request.headers.get('X-User-Id') or request.data.get('usuario_id')
    if not uid:
        return None
    try:
        return Usuario.objects.get(id=int(uid), activo=1)
    except (Usuario.DoesNotExist, ValueError):
        return None


def _log(usuario, accion, detalle='', ip=''):
    LogAcceso.objects.create(
        usuario=usuario, accion=accion, detalle=detalle,
        ip_address=ip, fecha=NOW()
    )


def _historial(usuario, accion, detalle='', id_contrasena=None):
    HistorialSeguridad.objects.create(
        usuario=usuario, accion=accion, detalle=detalle,
        id_contrasena=id_contrasena, fecha=NOW()
    )


# ── registro ───────────────────────────────────────────────────────────────────

@api_view(['POST'])
def registro(request):
    data = request.data
    nombre_usuario = data.get('nombre_usuario', '').strip()
    clave = data.get('clave', '')
    email = data.get('email', '').strip().lower()
    nombre_completo = data.get('nombre_completo', '').strip()

    if not all([nombre_usuario, clave, email]):
        return Response({'error': 'Todos los campos son requeridos'}, status=400)

    if not validar_email(email):
        return Response({'error': 'Email inválido'}, status=400)

    if Usuario.objects.filter(nombre_usuario=nombre_usuario).exists():
        return Response({'error': 'El nombre de usuario ya existe'}, status=409)

    if Usuario.objects.filter(email=email).exists():
        return Response({'error': 'El email ya está registrado'}, status=409)

    usuario = Usuario.objects.create(
        nombre_usuario=nombre_usuario,
        clave=hash_clave(clave),
        email=email,
        nombre_completo=nombre_completo,
        activo=1,
        creado_en=NOW(),
    )
    _historial(usuario, 'REGISTRO', 'Usuario registrado')
    return Response({'mensaje': 'Usuario registrado exitosamente', 'id': usuario.id}, status=201)


# ── login ──────────────────────────────────────────────────────────────────────

@api_view(['POST'])
def login(request):
    data = request.data
    nombre_usuario = data.get('nombre_usuario', '').strip()
    clave = data.get('clave', '')
    ip = request.META.get('REMOTE_ADDR', '')

    try:
        usuario = Usuario.objects.get(nombre_usuario=nombre_usuario)
    except Usuario.DoesNotExist:
        return Response({'error': 'Credenciales inválidas'}, status=401)

    # Bloqueo
    if usuario.bloqueado_hasta:
        try:
            bloqueado = datetime.strptime(usuario.bloqueado_hasta, '%Y-%m-%d %H:%M:%S')
            if datetime.now() < bloqueado:
                return Response({'error': f'Cuenta bloqueada hasta {usuario.bloqueado_hasta}'}, status=403)
            else:
                usuario.bloqueado_hasta = None
                usuario.save()
        except ValueError:
            pass

    exito = verificar_clave(clave, usuario.clave)
    IntentoLogin.objects.create(usuario=usuario, ip_address=ip, exito=int(exito), fecha=NOW())

    if not exito:
        # Contar fallos recientes
        hace5min = (datetime.now() - timedelta(minutes=5)).strftime('%Y-%m-%d %H:%M:%S')
        fallos = IntentoLogin.objects.filter(
            usuario=usuario, exito=0, fecha__gte=hace5min
        ).count()
        if fallos >= 5:
            usuario.bloqueado_hasta = (datetime.now() + timedelta(minutes=15)).strftime('%Y-%m-%d %H:%M:%S')
            usuario.save()
            return Response({'error': 'Cuenta bloqueada por 15 minutos'}, status=403)
        return Response({'error': 'Credenciales inválidas'}, status=401)

    _log(usuario, 'LOGIN', ip=ip)
    return Response({
        'mensaje': 'Login exitoso',
        'usuario': {
            'id': usuario.id,
            'nombre_usuario': usuario.nombre_usuario,
            'email': usuario.email,
            'nombre_completo': usuario.nombre_completo,
        }
    })


# ── contraseñas ────────────────────────────────────────────────────────────────

@api_view(['GET', 'POST'])
def contrasenas(request):
    usuario = _get_user(request)
    if not usuario:
        return Response({'error': 'No autenticado'}, status=401)

    if request.method == 'GET':
        items = Contrasena.objects.filter(usuario=usuario).select_related('categoria')
        resultado = []
        for c in items:
            resultado.append({
                'id': c.id,
                'servicio': c.servicio,
                'username': c.username,
                'contrasena': descifrar(c.contrasena),
                'nivel_seguridad': c.nivel_seguridad,
                'fecha_expiracion': c.fecha_expiracion,
                'notas': c.notas,
                'url': c.url,
                'categoria': c.categoria.nombre if c.categoria else None,
                'es_generada': bool(c.es_generada),
                'creado_en': c.creado_en,
            })
        return Response(resultado)

    # POST
    data = request.data
    servicio = data.get('servicio', '').strip()
    clave_texto = data.get('contrasena', '')
    username = data.get('username', '').strip()
    url = data.get('url', '').strip()
    notas = data.get('notas', '').strip()
    categoria_nombre = data.get('categoria', '')
    fecha_exp = data.get('fecha_expiracion', '')
    es_generada = data.get('es_generada', False)

    if not servicio or not clave_texto:
        return Response({'error': 'Servicio y contraseña son requeridos'}, status=400)

    categoria = None
    if categoria_nombre:
        categoria, _ = Categoria.objects.get_or_create(
            nombre=categoria_nombre,
            defaults={'creado_en': NOW()}
        )

    nivel = analizar_seguridad(clave_texto)
    c = Contrasena.objects.create(
        usuario=usuario,
        categoria=categoria,
        servicio=servicio,
        contrasena=cifrar(clave_texto),
        username=username,
        url=url,
        notas=notas,
        nivel_seguridad=nivel,
        fecha_expiracion=fecha_exp,
        es_generada=int(es_generada),
        creado_en=NOW(),
    )

    _historial(usuario, 'CREADA', f'Contraseña para {servicio}', id_contrasena=c.id)

    if nivel == 'DEBIL':
        AlertaSeguridad.objects.create(
            usuario=usuario, tipo='CONTRASENA_DEBIL',
            mensaje=f'La contraseña para {servicio} es débil',
            leida=0, fecha=NOW()
        )

    return Response({'mensaje': 'Contraseña guardada', 'id': c.id, 'nivel_seguridad': nivel}, status=201)


@api_view(['GET', 'PATCH', 'DELETE'])
def contrasena_detalle(request, pk):
    usuario = _get_user(request)
    if not usuario:
        return Response({'error': 'No autenticado'}, status=401)

    try:
        c = Contrasena.objects.get(id=pk, usuario=usuario)
    except Contrasena.DoesNotExist:
        return Response({'error': 'No encontrada'}, status=404)

    if request.method == 'GET':
        return Response({
            'id': c.id,
            'servicio': c.servicio,
            'username': c.username,
            'contrasena': descifrar(c.contrasena),
            'nivel_seguridad': c.nivel_seguridad,
            'fecha_expiracion': c.fecha_expiracion,
            'notas': c.notas,
            'url': c.url,
            'categoria': c.categoria.nombre if c.categoria else None,
            'creado_en': c.creado_en,
        })

    if request.method == 'PATCH':
        data = request.data
        if 'servicio' in data:
            c.servicio = data['servicio']
        if 'contrasena' in data:
            c.contrasena = cifrar(data['contrasena'])
            c.nivel_seguridad = analizar_seguridad(data['contrasena'])
        if 'username' in data:
            c.username = data['username']
        if 'url' in data:
            c.url = data['url']
        if 'notas' in data:
            c.notas = data['notas']
        if 'fecha_expiracion' in data:
            c.fecha_expiracion = data['fecha_expiracion']
        c.save()
        _historial(usuario, 'EDITADA', f'Contraseña para {c.servicio}', id_contrasena=c.id)
        return Response({'mensaje': 'Contraseña actualizada'})

    # DELETE
    servicio = c.servicio
    _historial(usuario, 'ELIMINADA', f'Contraseña para {servicio}', id_contrasena=c.id)
    c.delete()
    return Response({'mensaje': f'Contraseña de {servicio} eliminada'})


# ── generar contraseña ─────────────────────────────────────────────────────────

@api_view(['GET'])
def generar(request):
    longitud = int(request.query_params.get('longitud', 16))
    pwd = generar_contrasena(longitud)
    nivel = analizar_seguridad(pwd)
    return Response({'contrasena': pwd, 'nivel_seguridad': nivel})


# ── alertas ────────────────────────────────────────────────────────────────────

@api_view(['GET'])
def alertas(request):
    usuario = _get_user(request)
    if not usuario:
        return Response({'error': 'No autenticado'}, status=401)

    items = AlertaSeguridad.objects.filter(usuario=usuario).order_by('-fecha')
    return Response([{
        'id': a.id,
        'tipo': a.tipo,
        'mensaje': a.mensaje,
        'leida': bool(a.leida),
        'fecha': a.fecha,
    } for a in items])


@api_view(['PATCH'])
def marcar_alerta(request, pk):
    usuario = _get_user(request)
    if not usuario:
        return Response({'error': 'No autenticado'}, status=401)
    try:
        alerta = AlertaSeguridad.objects.get(id=pk, usuario=usuario)
        alerta.leida = 1
        alerta.save()
        return Response({'mensaje': 'Alerta marcada como leída'})
    except AlertaSeguridad.DoesNotExist:
        return Response({'error': 'No encontrada'}, status=404)


# ── historial ──────────────────────────────────────────────────────────────────

@api_view(['GET'])
def historial(request):
    usuario = _get_user(request)
    if not usuario:
        return Response({'error': 'No autenticado'}, status=401)

    items = HistorialSeguridad.objects.filter(usuario=usuario).order_by('-fecha')[:50]
    return Response([{
        'id': h.id,
        'accion': h.accion,
        'detalle': h.detalle,
        'fecha': h.fecha,
    } for h in items])


# ── resumen ────────────────────────────────────────────────────────────────────

@api_view(['GET'])
def resumen(request):
    usuario = _get_user(request)
    if not usuario:
        return Response({'error': 'No autenticado'}, status=401)

    total = Contrasena.objects.filter(usuario=usuario).count()
    fuertes = Contrasena.objects.filter(usuario=usuario, nivel_seguridad='FUERTE').count()
    medias = Contrasena.objects.filter(usuario=usuario, nivel_seguridad='MEDIA').count()
    debiles = Contrasena.objects.filter(usuario=usuario, nivel_seguridad='DEBIL').count()
    alertas_no_leidas = AlertaSeguridad.objects.filter(usuario=usuario, leida=0).count()

    return Response({
        'total_contrasenas': total,
        'fuertes': fuertes,
        'medias': medias,
        'debiles': debiles,
        'alertas_no_leidas': alertas_no_leidas,
        'puntuacion_seguridad': round((fuertes / total * 100) if total else 0, 1),
    })


# ── categorías ─────────────────────────────────────────────────────────────────

@api_view(['GET'])
def categorias(request):
    cats = Categoria.objects.all()
    return Response([{'id': c.id, 'nombre': c.nombre, 'descripcion': c.descripcion} for c in cats])
