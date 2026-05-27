from django.urls import path
from . import views

urlpatterns = [
    path('registro/', views.registro, name='registro'),
    path('login/', views.login, name='login'),
    path('contrasenas/', views.contrasenas, name='contrasenas'),
    path('contrasenas/<int:pk>/', views.contrasena_detalle, name='contrasena_detalle'),
    path('generar/', views.generar, name='generar'),
    path('alertas/', views.alertas, name='alertas'),
    path('alertas/<int:pk>/leer/', views.marcar_alerta, name='marcar_alerta'),
    path('historial/', views.historial, name='historial'),
    path('resumen/', views.resumen, name='resumen'),
    path('categorias/', views.categorias, name='categorias'),
]
