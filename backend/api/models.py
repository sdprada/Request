from django.db import models


class Usuario(models.Model):
    nombre_usuario = models.TextField(unique=True)
    clave = models.TextField()  # hashed with bcrypt
    email = models.TextField(unique=True)
    nombre_completo = models.TextField(default='')
    token_recuperacion = models.TextField(null=True, blank=True)
    token_expiracion = models.TextField(null=True, blank=True)
    bloqueado_hasta = models.TextField(null=True, blank=True)
    activo = models.IntegerField(default=1)
    creado_en = models.TextField(default='')

    class Meta:
        db_table = 'usuarios'


class Categoria(models.Model):
    nombre = models.TextField(unique=True)
    descripcion = models.TextField(default='')
    creado_en = models.TextField(default='')

    class Meta:
        db_table = 'categorias'


class Contrasena(models.Model):
    usuario = models.ForeignKey(Usuario, on_delete=models.CASCADE, db_column='usuario_id')
    categoria = models.ForeignKey(Categoria, on_delete=models.SET_NULL, null=True, blank=True, db_column='categoria_id')
    servicio = models.TextField()          # nombre del sitio/app
    contrasena = models.TextField()        # cifrada con Fernet
    nivel_seguridad = models.TextField(default='MEDIA')
    fecha_expiracion = models.TextField(null=True, blank=True)
    es_generada = models.IntegerField(default=0)
    notas = models.TextField(default='')
    url = models.TextField(default='')
    username = models.TextField(default='')
    creado_en = models.TextField(default='')

    class Meta:
        db_table = 'contrasenas'


class HistorialSeguridad(models.Model):
    usuario = models.ForeignKey(Usuario, on_delete=models.CASCADE, db_column='usuario_id')
    id_contrasena = models.IntegerField(null=True, blank=True)
    accion = models.TextField()
    detalle = models.TextField(default='')
    fecha = models.TextField(default='')

    class Meta:
        db_table = 'historial_seguridad'


class AlertaSeguridad(models.Model):
    usuario = models.ForeignKey(Usuario, on_delete=models.CASCADE, db_column='usuario_id')
    tipo = models.TextField()
    mensaje = models.TextField()
    leida = models.IntegerField(default=0)
    fecha = models.TextField(default='')

    class Meta:
        db_table = 'alertas_seguridad'


class IntentoLogin(models.Model):
    usuario = models.ForeignKey(Usuario, on_delete=models.CASCADE, db_column='usuario_id')
    ip_address = models.TextField(default='')
    exito = models.IntegerField(default=0)
    fecha = models.TextField(default='')

    class Meta:
        db_table = 'intentos_login'


class LogAcceso(models.Model):
    usuario = models.ForeignKey(Usuario, on_delete=models.CASCADE, db_column='usuario_id')
    accion = models.TextField()
    ip_address = models.TextField(default='')
    detalle = models.TextField(default='')
    fecha = models.TextField(default='')

    class Meta:
        db_table = 'logs_acceso'
