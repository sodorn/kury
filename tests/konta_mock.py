"""BZ1: atrapa serwera kont Supabase do testu tests/konta_test.tscn.
Obsluguje: /auth/v1/signup, /auth/v1/token (password, refresh_token),
/rest/v1/rpc/claim_farm, /rest/v1/rpc/my_farms. Uruchamia: tools/test_konta.sh."""
import json
import sys
from http.server import BaseHTTPRequestHandler, HTTPServer

USERS = {}      # email -> haslo
OWNED = {}      # kod -> email
TOKENS = {}     # token -> email
PINS = {"111111": "0000"}
LOG = []


class H(BaseHTTPRequestHandler):
    def log_message(self, *a):
        pass

    def _send(self, code, data):
        raw = json.dumps(data).encode()
        self.send_response(code)
        self.send_header("Content-Type", "application/json")
        self.send_header("Content-Length", str(len(raw)))
        self.end_headers()
        self.wfile.write(raw)

    def do_POST(self):
        body = json.loads(self.rfile.read(int(self.headers.get("Content-Length", 0))) or b"{}")
        auth = self.headers.get("Authorization", "")
        LOG.append(self.path)
        if self.path == "/auth/v1/signup":
            e = body["email"]
            if e in USERS:
                return self._send(422, {"error_code": "user_already_exists", "msg": "User already registered"})
            USERS[e] = body["password"]
            return self._session(e)
        if self.path.startswith("/auth/v1/token?grant_type=password"):
            if USERS.get(body["email"]) != body["password"]:
                return self._send(400, {"error_code": "invalid_credentials", "msg": "Invalid login credentials"})
            return self._session(body["email"])
        if self.path.startswith("/auth/v1/token?grant_type=refresh_token"):
            e = TOKENS.get("r:" + body.get("refresh_token", ""))
            if not e:
                return self._send(400, {"error_code": "refresh_token_not_found"})
            return self._session(e)
        user = TOKENS.get(auth.replace("Bearer ", ""))
        if self.path == "/rest/v1/rpc/claim_farm":
            if not user:
                return self._send(200, "niezalogowany")
            code, pin = body.get("p_code"), body.get("p_pin")
            if code not in PINS:
                return self._send(200, "brak_fermy")
            if OWNED.get(code) == user:
                return self._send(200, "juz_twoja")
            if code in OWNED:
                return self._send(200, "zajeta")
            if pin != PINS[code]:
                return self._send(200, "zly_pin")
            OWNED[code] = user
            return self._send(200, "ok")
        if self.path == "/rest/v1/rpc/my_farms":
            return self._send(200, [c for c, u in OWNED.items() if u == user])
        self._send(404, {})

    def _session(self, e):
        n = len(TOKENS)
        TOKENS["a%d" % n] = e
        TOKENS["r:r%d" % n] = e
        self._send(200, {"access_token": "a%d" % n, "refresh_token": "r%d" % n, "expires_in": 3600,
                         "user": {"id": "u-" + e}})


if __name__ == "__main__":
    HTTPServer(("127.0.0.1", int(sys.argv[1])), H).serve_forever()
