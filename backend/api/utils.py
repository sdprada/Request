import re
import random
import string
import bcrypt
from cryptography.fernet import Fernet
from django.conf import settings


# ── Fernet encryption ──────────────────────────────────────────────────────────
_fernet = Fernet(settings.FERNET_KEY)


def cifrar(texto: str) -> str:
    return _fernet.encrypt(texto.encode()).decode()


def descifrar(token: str) -> str:
    try:
        return _fernet.decrypt(token.encode()).decode()
    except Exception:
        return '***error***'


# ── bcrypt helpers ─────────────────────────────────────────────────────────────
def hash_clave(clave: str) -> str:
    salt = bcrypt.gensalt()
    return bcrypt.hashpw(clave.encode(), salt).decode()


def verificar_clave(clave: str, hashed: str) -> bool:
    try:
        return bcrypt.checkpw(clave.encode(), hashed.encode())
    except Exception:
        return False


# ── password generator ─────────────────────────────────────────────────────────
def generar_contrasena(longitud: int = 16) -> str:
    chars = string.ascii_letters + string.digits + '!@#$%^&*()'
    pwd = [
        random.choice(string.ascii_uppercase),
        random.choice(string.ascii_lowercase),
        random.choice(string.digits),
        random.choice('!@#$%^&*()'),
    ]
    pwd += [random.choice(chars) for _ in range(longitud - 4)]
    random.shuffle(pwd)
    return ''.join(pwd)


# ── security analyzer ──────────────────────────────────────────────────────────
def analizar_seguridad(clave: str) -> str:
    puntos = 0
    if len(clave) >= 12:
        puntos += 1
    if re.search(r'[A-Z]', clave):
        puntos += 1
    if re.search(r'[a-z]', clave):
        puntos += 1
    if re.search(r'\d', clave):
        puntos += 1
    if re.search(r'[!@#$%^&*()_+\-=\[\]{}|;:,.<>?]', clave):
        puntos += 1
    if puntos >= 4:
        return 'FUERTE'
    elif puntos >= 2:
        return 'MEDIA'
    return 'DEBIL'


# ── email validator ────────────────────────────────────────────────────────────
def validar_email(email: str) -> bool:
    pattern = r'^[a-zA-Z0-9._%+\-]+@[a-zA-Z0-9.\-]+\.[a-zA-Z]{2,}$'
    return bool(re.match(pattern, email))
