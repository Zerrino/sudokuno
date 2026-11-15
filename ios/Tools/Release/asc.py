"""Petit client App Store Connect (stdlib + openssl). Ne jamais afficher la clé ni le jeton."""
import base64, json, os, subprocess, time, urllib.request, urllib.error

_CFG = json.load(open(os.path.expanduser('~/.config/asc-mcp/companies.json')))['companies'][0]
BASE = 'https://api.appstoreconnect.apple.com'
_tok = None


def _b64(b):
    return base64.urlsafe_b64encode(b).rstrip(b'=').decode()


def _der_to_raw(der):
    # SEQUENCE { INTEGER r, INTEGER s }
    i = 2 if der[1] < 0x80 else 2 + (der[1] & 0x7F)
    out = b''
    for _ in range(2):
        assert der[i] == 0x02
        ln = der[i + 1]
        v = der[i + 2:i + 2 + ln].lstrip(b'\x00')
        out += v.rjust(32, b'\x00')
        i += 2 + ln
    return out


def token():
    global _tok
    if _tok and _tok[1] > time.time() + 60:
        return _tok[0]
    now = int(time.time())
    h = _b64(json.dumps({'alg': 'ES256', 'kid': _CFG['key_id'], 'typ': 'JWT'}).encode())
    p = _b64(json.dumps({'iss': _CFG['issuer_id'], 'iat': now, 'exp': now + 1100,
                         'aud': 'appstoreconnect-v1'}).encode())
    msg = f'{h}.{p}'.encode()
    der = subprocess.run(['openssl', 'dgst', '-sha256', '-sign', os.path.expanduser(_CFG['key_path'])],
                         input=msg, capture_output=True, check=True).stdout
    _tok = (f'{h}.{p}.{_b64(_der_to_raw(der))}', now + 1100)
    return _tok[0]


def call(method, path, body=None, raw=None, headers=None):
    url = path if path.startswith('http') else BASE + path
    data = raw if raw is not None else (json.dumps(body).encode() if body is not None else None)
    h = {'Authorization': f'Bearer {token()}'}
    if body is not None:
        h['Content-Type'] = 'application/json'
    h.update(headers or {})
    req = urllib.request.Request(url, data=data, method=method, headers=h)
    try:
        with urllib.request.urlopen(req) as r:
            txt = r.read()
            return r.status, (json.loads(txt) if txt else None)
    except urllib.error.HTTPError as e:
        txt = e.read()
        try:
            return e.code, json.loads(txt)
        except Exception:
            return e.code, txt.decode(errors='replace')


def get(path):
    return call('GET', path)


def post(path, body):
    return call('POST', path, body)


def patch(path, body):
    return call('PATCH', path, body)
