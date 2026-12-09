"""Достаёт app.html прототипа из зашифрованного app.bin (используется только при сборке в Codemagic).
Пароль берётся из переменной окружения FLATRADAR_PW (секрет в Codemagic, в репозитории его нет).
Использование: python3 ios/scripts/unseal.py app.bin ios/Resources/app.html
"""
import base64, json, os, sys
from cryptography.hazmat.primitives.ciphers.aead import AESGCM
from cryptography.hazmat.primitives.kdf.pbkdf2 import PBKDF2HMAC
from cryptography.hazmat.primitives import hashes

src, dst = sys.argv[1], sys.argv[2]
pw = os.environ.get("FLATRADAR_PW")
if not pw:
    sys.exit("FLATRADAR_PW не задан (Codemagic → Environment variables → группа flatradar)")
raw = open(src, "rb").read()
assert raw[:3] == b"FR1", "неизвестный формат"
it = int.from_bytes(raw[3:7], "big"); salt, iv, ct = raw[7:23], raw[23:35], raw[35:]
key = PBKDF2HMAC(algorithm=hashes.SHA256(), length=32, salt=salt, iterations=it).derive(pw.encode())
data = json.loads(AESGCM(key).decrypt(iv, ct, None))
doc = next(d for d in data["docs"] if d["name"].endswith(".html"))
os.makedirs(os.path.dirname(dst), exist_ok=True)
open(dst, "wb").write(base64.b64decode(doc["data"]))
print("ok:", dst)
