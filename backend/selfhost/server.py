"""Optional WordMaster self-hosted backend. No paid API, no deployment by default."""
import json
import os
import re
import sqlite3
from datetime import datetime, timezone
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path
from urllib.error import HTTPError, URLError
from urllib.parse import urlparse, parse_qs, quote
from urllib.request import Request, urlopen
import billing

ROOT = Path(__file__).resolve().parent
DB = Path(os.environ.get("WM_DATABASE", str(ROOT / "wordmaster.sqlite3")))
SUPABASE = os.environ.get("WM_SUPABASE_URL", "").rstrip("/")
PUBLIC_KEY = os.environ.get("WM_SUPABASE_PUBLISHABLE_KEY", "")
SERVICE_KEY = os.environ.get("WM_SUPABASE_SERVICE_ROLE_KEY", "")
MODEL = os.environ.get("WM_OLLAMA_MODEL", "")
AI_ENABLED = os.environ.get("WM_ENABLE_AI") == "1" and bool(MODEL)
ADMIN_ENABLED = os.environ.get("WM_ENABLE_ADMIN") == "1"
DELETE_ENABLED = os.environ.get("WM_ENABLE_DELETE") == "1" and bool(SERVICE_KEY)
LANGS = frozenset("ar en fr de es it pt nl tr ru zh ja ko el hi sv pl id uk ro".split())
LEVELS = frozenset("A1 A2 B1 B2 C1 C2".split())
MAX_BODY = 12000

def db():
    con = sqlite3.connect(DB, timeout=10)
    con.row_factory = sqlite3.Row
    return con

def initialize():
    with db() as con:
        con.executescript("""
        CREATE TABLE IF NOT EXISTS content(
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          language TEXT NOT NULL, word TEXT NOT NULL, translation TEXT NOT NULL,
          topic TEXT NOT NULL, level TEXT NOT NULL, example TEXT NOT NULL DEFAULT '',
          published INTEGER NOT NULL DEFAULT 0 CHECK(published IN (0,1)),
          UNIQUE(language,word,translation)
        );
        CREATE TABLE IF NOT EXISTS billing_receipts(
          token TEXT PRIMARY KEY, user_id TEXT NOT NULL, product TEXT NOT NULL
        );
        CREATE TABLE IF NOT EXISTS quota(
          user_id TEXT NOT NULL, day TEXT NOT NULL, count INTEGER NOT NULL,
          PRIMARY KEY(user_id,day)
        );
        """)

def json_request(url, method="GET", data=None, headers=None, timeout=20):
    h = {"Accept": "application/json", **(headers or {})}
    body = None
    if data is not None:
        h["Content-Type"] = "application/json"
        body = json.dumps(data).encode("utf-8")
    with urlopen(Request(url, data=body, headers=h, method=method), timeout=timeout) as res:
        raw = res.read(1024*1024+1)
        if len(raw)>1024*1024:
            raise ValueError("Upstream response too large")
        return json.loads(raw) if raw else {}

def auth_ready():
    return bool(PUBLIC_KEY and SUPABASE.startswith("https://") and urlparse(SUPABASE).netloc)

def auth_user(token):
    if not auth_ready() or not token or len(token)>8192:
        return None
    try:
        user = json_request(SUPABASE+"/auth/v1/user", headers={
            "apikey": PUBLIC_KEY, "Authorization": "Bearer "+token})
        if isinstance(user,dict) and re.fullmatch(r"[0-9a-fA-F-]{36}",str(user.get("id",""))):
            return user
    except (HTTPError, URLError, ValueError, TimeoutError):
        pass
    return None

def is_admin(user):
    return bool(user and isinstance(user.get("app_metadata"),dict)
                and user["app_metadata"].get("wordmaster_admin") is True)

def clean_text(value, limit, required=True):
    if not isinstance(value,str): raise ValueError("Invalid text")
    value=value.strip()
    if len(value)>limit or (required and not value):raise ValueError("Invalid text length")
    return value

def validate_word(data):
    lang=data.get("language")
    level=data.get("level","A1")
    if lang not in LANGS or level not in LEVELS: raise ValueError("Invalid language or level")
    published=data.get("published",False)
    if not isinstance(published,bool):raise ValueError("Invalid publish status")
    return (lang,clean_text(data.get("word",""),200),
            clean_text(data.get("translation",""),200),
            clean_text(data.get("topic",""),80),level,
            clean_text(data.get("example",""),1000,False),int(published))

def consume_quota(user_id, limit=5):
    day=datetime.now(timezone.utc).date().isoformat()
    with db() as con:
        con.execute("BEGIN IMMEDIATE")
        con.execute("DELETE FROM quota WHERE day < ?", (day,))
        row=con.execute("SELECT count FROM quota WHERE user_id=? AND day=?",(user_id,day)).fetchone()
        if row and row["count"]>=limit:return False
        con.execute("INSERT INTO quota(user_id,day,count) VALUES(?,?,1) ON CONFLICT(user_id,day) DO UPDATE SET count=count+1",(user_id,day))
        return True

def delete_account(user, token):
    # The authenticated caller's user ID is derived server-side, never accepted from input.
    json_request(SUPABASE+"/auth/v1/logout?scope=global","POST",headers={
        "apikey":PUBLIC_KEY,"Authorization":"Bearer "+token})
    json_request(SUPABASE+"/auth/v1/admin/users/"+quote(user["id"],safe=""),"DELETE",headers={
        "apikey":SERVICE_KEY,"Authorization":"Bearer "+SERVICE_KEY})
    with db() as con:
        con.execute("DELETE FROM quota WHERE user_id=?",(user["id"],))
        con.execute("DELETE FROM billing_receipts WHERE user_id=?",(user["id"],))

class Handler(BaseHTTPRequestHandler):
    server_version="WordMaster"
    def log_message(self, *_):pass  # Do not log credentials, prompts, or account identifiers.
    def send_json(self,status,obj):
        self.send_bytes(status,json.dumps(obj,ensure_ascii=False).encode("utf-8"),"application/json; charset=utf-8")
    def send_bytes(self,status,body,kind):
        self.send_response(status)
        self.send_header("Content-Type",kind)
        self.send_header("Content-Length",str(len(body)))
        self.send_header("Cache-Control","no-store")
        self.send_header("X-Content-Type-Options","nosniff")
        self.send_header("Referrer-Policy","no-referrer")
        self.send_header("X-Frame-Options","DENY")
        self.end_headers()
        self.wfile.write(body)
    def bearer(self):
        value=self.headers.get("Authorization","")
        return value[7:] if value.startswith("Bearer ") else ""
    def body(self):
        n=int(self.headers.get("Content-Length","0"))
        if n<1 or n>MAX_BODY:raise ValueError("Invalid request size")
        data=json.loads(self.rfile.read(n))
        if not isinstance(data,dict):raise ValueError("Invalid JSON object")
        return data
    def require_user(self,admin=False):
        user=auth_user(self.bearer())
        if not user:
            self.send_json(401,{"error":"Authentication required"});return None
        if admin and (not ADMIN_ENABLED or not is_admin(user)):
            self.send_json(403,{"error":"Administrator access required"});return None
        return user
    def do_GET(self):
        u=urlparse(self.path)
        if u.path=="/health":
            return self.send_json(200,{"ai":AI_ENABLED and auth_ready(),"admin":ADMIN_ENABLED and auth_ready(),"delete":DELETE_ENABLED and auth_ready(),"content":True,"billing":billing.ENABLED and auth_ready()})
        if u.path=="/admin" and ADMIN_ENABLED:
            return self.send_bytes(200,(ROOT/"admin.html").read_bytes(),"text/html; charset=utf-8")
        if u.path=="/api/content":
            lang=parse_qs(u.query).get("language",[""])[0]
            if lang not in LANGS:return self.send_json(400,{"error":"Invalid language"})
            with db() as con:
                rows=con.execute("SELECT id,language,word,translation,topic,level,example FROM content WHERE language=? AND published=1 ORDER BY id LIMIT 500",(lang,)).fetchall()
            return self.send_json(200,{"words":[dict(r) for r in rows]})
        if u.path=="/api/admin/content":
            if not self.require_user(admin=True):return
            with db() as con:rows=con.execute("SELECT * FROM content ORDER BY id DESC LIMIT 1000").fetchall()
            return self.send_json(200,{"words":[dict(r) for r in rows]})
        return self.send_json(404,{"error":"Not found"})
    def do_POST(self):
        path=urlparse(self.path).path
        try:
            data=self.body()
            if path=="/api/admin/login":
                if not ADMIN_ENABLED or not auth_ready():return self.send_json(403,{"error":"Administration disabled"})
                try:
                    auth=json_request(SUPABASE+"/auth/v1/token?grant_type=password","POST",{
                        "email":clean_text(data.get("email",""),320),
                        "password":clean_text(data.get("password",""),1000)},{"apikey":PUBLIC_KEY})
                    token=auth.get("access_token","")
                    if not is_admin(auth_user(token)):return self.send_json(403,{"error":"Administrator access required"})
                    return self.send_json(200,{"access_token":token})
                except (HTTPError,URLError,ValueError,TimeoutError):
                    return self.send_json(401,{"error":"Sign-in failed"})
            if path in ("/api/admin/content","/api/admin/remove"):
                if not self.require_user(admin=True):return
                with db() as con:
                    if path.endswith("remove"):
                        id=data.get("id")
                        if type(id) is not int or id<1:raise ValueError("Invalid ID")
                        con.execute("DELETE FROM content WHERE id=?",(id,))
                    else:
                        fields=validate_word(data)
                        id=data.get("id")
                        if id is None:
                            con.execute("INSERT INTO content(language,word,translation,topic,level,example,published) VALUES(?,?,?,?,?,?,?)",fields)
                        else:
                            if type(id) is not int or id<1:raise ValueError("Invalid ID")
                            con.execute("UPDATE content SET language=?,word=?,translation=?,topic=?,level=?,example=?,published=? WHERE id=?",(*fields,id))
                return self.send_json(200,{"ok":True})
            if path in ("/api/billing/verify","/api/billing/status"):
                if not billing.ENABLED:return self.send_json(503,{"error":"Billing disabled"})
                user=self.require_user()
                if not user:return
                user_id=user["id"]
                try:
                    if path.endswith("verify"):
                        product=data.get("product","")
                        token=data.get("token","")
                        if not billing.verify(product,token,user_id):return self.send_json(403,{"error":"Purchase not verified"})
                        with db() as con:
                            previous=con.execute("SELECT user_id FROM billing_receipts WHERE token=?",(token,)).fetchone()
                            if previous and previous["user_id"]!=user_id:return self.send_json(403,{"error":"Purchase belongs to another account"})
                            con.execute("INSERT OR IGNORE INTO billing_receipts(token,user_id,product) VALUES(?,?,?)",(token,user_id,product))
                        return self.send_json(200,{"active":True})
                    with db() as con:
                        receipts=con.execute("SELECT token,product FROM billing_receipts WHERE user_id=? LIMIT 50",(user_id,)).fetchall()
                    active=any(billing.verify(row["product"],row["token"],user_id) for row in receipts)
                    return self.send_json(200,{"active":active})
                except Exception:
                    return self.send_json(502,{"error":"Purchase verification unavailable"})
            if path=="/api/tutor":
                if not AI_ENABLED:return self.send_json(503,{"error":"AI tutor is not configured"})
                user=self.require_user()
                if not user:return
                prompt=clean_text(data.get("prompt",""),1500)
                lang=data.get("language","")
                if lang not in LANGS:raise ValueError("Unsupported language")
                if not consume_quota(user["id"]):return self.send_json(429,{"error":"Daily limit reached"})
                response=json_request("http://127.0.0.1:11434/api/chat","POST",{
                    "model":MODEL,"stream":False,
                    "messages":[{"role":"system","content":"You are a language learning tutor. Teach, correct grammar, and give examples. The target language is "+lang+". Explain in Arabic or English as appropriate. Keep answers short and mark uncertainty."},{"role":"user","content":prompt}],
                    "options":{"num_predict":500}},timeout=90)
                reply=response.get("message",{}).get("content","")
                if not isinstance(reply,str) or not reply.strip():return self.send_json(502,{"error":"Local model did not return a reply"})
                return self.send_json(200,{"reply":reply[:12000]})
            if path=="/api/delete-account":
                if not DELETE_ENABLED:return self.send_json(503,{"error":"Account deletion is not configured"})
                user=self.require_user()
                if not user:return
                if data.get("confirmation")!="DELETE":raise ValueError("Confirmation required")
                delete_account(user,self.bearer())
                return self.send_json(200,{"ok":True})
            return self.send_json(404,{"error":"Not found"})
        except (ValueError, TypeError, KeyError):
            return self.send_json(400,{"error":"Invalid request"})
        except sqlite3.IntegrityError:
            return self.send_json(409,{"error":"Duplicate entry"})
        except (HTTPError,URLError,TimeoutError,sqlite3.Error):
            return self.send_json(502,{"error":"Service unavailable"})

if __name__=="__main__":
    initialize()
    # Keep this listener private; expose via a TLS reverse proxy with request-size/rate limits.
    ThreadingHTTPServer(("127.0.0.1",int(os.environ.get("WM_PORT","8765"))),Handler).serve_forever()
