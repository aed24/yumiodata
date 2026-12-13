#!/usr/bin/env python3
"""End-to-end API tests over real HTTP. Starts a throw-away MySQL (port 3398) and API (port 8098).
Usage: python3 tests/api_test.py"""
import concurrent.futures, hashlib, hmac, json, os, pathlib, shutil, subprocess, sys, tempfile, time, urllib.error, urllib.request, uuid

API = pathlib.Path(__file__).resolve().parents[1]
DB = API.parent / "yumio-db"
TMP = pathlib.Path(tempfile.mkdtemp(prefix="yumio", dir="/tmp"))
SOCK = TMP / "s.sock"
BASE = "http://127.0.0.1:8098/api"
SECRET = "test-webhook-secret-0123456789abcdef"
results = []

def sql(q):
    r = subprocess.run(["mysql", "--no-defaults", "--default-character-set=utf8mb4", "-uroot", "-S", str(SOCK), "-N", "-B"],
                       input=q, text=True, capture_output=True)
    if r.returncode:
        raise RuntimeError(r.stderr)
    return r.stdout.strip()

def call(method, path, body=None, token=None, headers=None, raw=None):
    h = {"Accept": "application/json", **(headers or {})}
    data = raw
    if body is not None:
        data = json.dumps(body).encode(); h["Content-Type"] = "application/json"
    if token:
        h["Authorization"] = "Bearer " + token
    try:
        with urllib.request.urlopen(urllib.request.Request(BASE + path, data, h, method=method)) as r:
            t = r.read(); code = r.status
    except urllib.error.HTTPError as e:
        t = e.read(); code = e.code
    try:
        return code, json.loads(t) if t else None
    except ValueError:
        return code, t

def check(name, passed, detail=""):
    results.append(bool(passed))
    print(("PASS  " if passed else "FAIL  ") + name + ("" if passed else f"   -> {str(detail)[:600]}"))

def login(email):
    code, r = call("POST", "/auth/login", {"email": email, "password": "yumio123"})
    assert code == 200, r
    return r["token"]

def key():
    return {"Idempotency-Key": str(uuid.uuid4())}

def tests():
    code, r = call("GET", "/reels"); check("No token -> 401", code == 401, r)
    code, r = call("POST", "/auth/login", {"email": "ayse@example.com", "password": "wrong"}); check("Wrong password -> 401", code == 401, r)
    new = {"full_name": "New User", "email": "new@example.com", "phone": "+900000000099", "password": "secret-pass"}
    code, r = call("POST", "/auth/register", new); check("Register returns a session", code == 201 and r["user"]["role"] == "CUSTOMER", r)
    fresh = r["token"]
    code, r = call("POST", "/auth/register", new); check("Duplicate email -> 409", code == 409 and "already registered" in r["message"], r)
    code, r = call("POST", "/auth/register", {**new, "email": "x@example.com", "phone": "+900000000098", "role": "ADMIN"}); check("Cannot register as admin", code == 422, r)

    burak, ceren, admin = login("burak@example.com"), login("ceren@example.com"), login("admin@example.com")
    mert, picker, courier = login("mert@example.com"), login("picker2@example.com"), login("courier2@example.com")
    code, r = call("GET", "/admin/users", token=burak); check("Customer cannot open admin data", code == 403, r)

    code, r = call("GET", "/reels?address_id=2", token=burak)
    check("Reels feed: first page of approved recipes with ingredients", code == 200 and len(r["data"]) == 10 and r["next_page"] == 2 and all(x["ingredients"] for x in r["data"]), r)
    code, r = call("GET", "/recipes/5", token=burak); check("Draft recipe is hidden", code == 404, r)
    code, r = call("GET", "/recipes/2?address_id=2", token=burak); check("Recipe detail, customer may rate", code == 200 and r["can_rate"] is True, r)
    code, r = call("GET", "/products?address_id=2&q=cream", token=burak); check("Product search", code == 200 and len(r["data"]) == 3, r)

    code, r = call("GET", "/districts", token=fresh); check("Only served districts are offered", r == ["Ataşehir", "Bakırköy", "Beşiktaş", "Kadıköy", "Şişli"], r)
    addr = {"label": "Home", "district": "Kadıköy", "address_line": "Demo 1", "latitude": 40.99, "longitude": 29.02}
    code, r = call("POST", "/addresses", addr, fresh); check("Create address", code == 201, r); aid = r["address_id"]
    code, r = call("PUT", f"/addresses/{aid}", {**addr, "label": "Flat"}, burak); check("Another user's address -> 404", code == 404, r)
    code, r = call("DELETE", f"/addresses/{aid}", token=fresh); check("Delete unused address", code == 204, r)
    code, r = call("DELETE", "/addresses/2", token=burak); check("Address with orders -> 409", code == 409, r)

    code, r = call("PUT", "/cart/6?address_id=2", {"quantity": 2}, burak); check("Manual add to cart", code == 200 and float(r["subtotal"]) == 49.8, r)
    code, r = call("PUT", "/cart/6", {"quantity": 11}, burak); check("TC-05 quantity 11 -> BR-05", code == 422 and r["rule"] == "BR-05", r)
    code, r = call("POST", "/checkout", {"address_id": 2}, burak, key()); check("TC-01 small basket -> BR-02", code == 422 and r["rule"] == "BR-02", r)
    call("DELETE", "/cart", token=burak)
    code, r = call("POST", "/recipes/1/add-to-cart", {"address_id": 2, "servings": 2}, burak)
    check("One-tap add returns every ingredient", code == 200 and len(r["ingredients"]) == 5, r)
    code, r = call("GET", "/cart?address_id=2", token=burak); check("Cart totals", code == 200 and r["total"] == round(r["subtotal"] + 29.9, 2), r)
    code, r = call("POST", "/checkout", {"address_id": 2}, burak); check("Checkout needs an idempotency key", code == 400, r)
    k = key()
    with concurrent.futures.ThreadPoolExecutor(2) as ex:
        a, b = ex.map(lambda _: call("POST", "/checkout", {"address_id": 2}, burak, k), range(2))
    check("Double tap over HTTP -> one order", a[0] == b[0] == 201 and a[1]["order_id"] == b[1]["order_id"], (a, b))
    order = a[1]; oid = order["order_id"]
    code, r = call("GET", f"/orders/{oid}", token=ceren); check("Another user's order -> 404", code == 404, r)

    body = json.dumps({"order_id": oid, "amount": order["total"], "method": "CARD", "provider_ref": "gw-1", "card_last4": "4242"}).encode()
    h = {"Content-Type": "application/json"}
    code, r = call("POST", "/payments/webhook", raw=body, headers={**h, "X-Signature": "bad"}); check("Unsigned webhook -> 401", code == 401, r)
    sig = hmac.new(SECRET.encode(), body, hashlib.sha256).hexdigest()
    code, r = call("POST", "/payments/webhook", raw=body, headers={**h, "X-Signature": sig}); check("Signed webhook accepted", code == 200, r)
    code, r = call("GET", f"/orders/{oid}", token=burak); check("Order confirmed after payment", r["status"] == "CONFIRMED" and r["payment_status"] == "CAPTURED", r)
    check("Order history comes from the audit log", [x["status"] for x in r["history"]] == ["CONFIRMED"], r["history"])

    code, r = call("GET", "/staff/orders", token=picker); check("Picker sees the order without contact data", any(o["order_id"] == oid and "phone" not in o for o in r), r)
    code, r = call("PATCH", f"/orders/{oid}/status", {"status": "DELIVERED"}, picker); check("Picker cannot deliver -> BR-07", code == 422 and r["rule"] == "BR-07", r)
    code, r = call("PATCH", f"/orders/{oid}/status", {"status": "PICKING"}, picker); check("Picker starts picking", code == 200, r)
    code, r = call("PATCH", f"/orders/{oid}/cancel", token=burak); check("TC-02 cancel after picking -> BR-08", code == 422 and r["rule"] == "BR-08", r)
    code, r = call("PATCH", f"/orders/{oid}/status", {"status": "OUT_FOR_DELIVERY"}, courier); check("Courier picks up", code == 200, r)
    time.sleep(1.1)
    code, r = call("PATCH", f"/orders/{oid}/status", {"status": "DELIVERED"}, courier); check("Courier delivers", code == 200, r)

    code, r = call("POST", "/recipes/2/ratings", {"score": 5, "comment": "Good"}, burak); check("Rate a delivered recipe", code == 201, r)
    code, r = call("POST", "/recipes/2/ratings", {"score": 4}, burak); check("TC-04 second rating -> 409", code == 409 and r["rule"] == "BR-12", r)
    code, r = call("POST", "/recipes/3/ratings", {"score": 5}, burak); check("Rating without purchase -> BR-12", code == 422 and r["rule"] == "BR-12", r)

    b = "xBOUNDx"; clip = b"\x00\x00\x00\x18ftypmp42\x00\x00\x00\x00mp42isom" + b"\x00" * 64
    form = (f'--{b}\r\nContent-Disposition: form-data; name="video"; filename="a.mp4"\r\nContent-Type: video/mp4\r\n\r\n').encode() + clip + f"\r\n--{b}--\r\n".encode()
    code, r = call("POST", "/creator/videos", raw=form, token=mert, headers={"Content-Type": f"multipart/form-data; boundary={b}"})
    check("Creator uploads a video", code == 201, r); url = r["video_url"]
    req = urllib.request.Request("http://127.0.0.1:8098" + url, headers={"Range": "bytes=0-3"})
    with urllib.request.urlopen(req) as resp: check("Video supports Range (needed by iOS)", resp.status == 206)
    (API / "storage/app/private/videos" / url.rsplit("/", 1)[1]).unlink()
    rec = {"title": "Test Omelette", "video_url": url, "duration_sec": 30, "servings": 2, "prep_minutes": 10,
           "ingredients": [{"product_id": 15, "amount": 3, "display_text": "3 eggs"}, {"product_id": 14, "amount": 10, "display_text": "10 g butter"}]}
    code, r = call("POST", "/creator/recipes", rec, mert); check("Creator saves a draft", code == 201, r); rid = r["recipe_id"]
    code, r = call("PATCH", f"/creator/recipes/{rid}/status", {"action": "submit"}, mert); check("Submit with 2 ingredients -> BR-10", code == 422 and r["rule"] == "BR-10", r)
    rec["ingredients"].append({"product_id": 16, "amount": 100, "display_text": "1 tomato"})
    code, r = call("PUT", f"/creator/recipes/{rid}", rec, mert); check("Edit draft", code == 200, r)
    code, r = call("PATCH", f"/creator/recipes/{rid}/status", {"action": "submit"}, mert); check("Submit with 3 ingredients", code == 200, r)
    code, r = call("PUT", f"/creator/recipes/{rid}", rec, mert); check("Submitted recipe is locked", code == 409, r)
    code, r = call("PUT", "/creator/recipes/1", rec, mert); check("Another creator's recipe -> 404", code == 404, r)
    code, r = call("PATCH", f"/admin/recipes/{rid}", {"status": "APPROVED"}, admin); check("Admin approves", code == 200, r)
    code, r = call("GET", f"/recipes/{rid}", token=burak); check("Approved recipe is visible", code == 200, r)
    code, r = call("GET", "/creator/recipes", token=mert); check("Creator earnings", code == 200 and float(r["earnings"]) == float(sql("SELECT earnings FROM yumio.v_creator_earnings WHERE creator_id=3")), r)

    prod = {"barcode": "8690000000011", "product_name": "Mushrooms 250 g", "category": "PRODUCE", "pack_size": 250, "pack_unit": "g", "price": 59.9, "is_active": True}
    code, r = call("PUT", "/admin/products/1", prod, admin); check("Admin changes a price", code == 200, r)
    code, r = call("GET", f"/orders/{oid}", token=burak); check("TC-03 paid price stays 54.90", [i["unit_price"] for i in r["items"] if i["product_id"] == 1] == ["54.90"], r["items"])
    code, r = call("PUT", "/admin/products/1", {**prod, "price": 0}, admin); check("Price 0 -> BR-13", code == 422 and r["rule"] == "BR-13", r)
    code, r = call("GET", "/admin/audit", token=admin); check("Audit log names the admin", any(x["action"] == "PRICE_CHANGE" and x["new_value"] == "59.90" and x["actor"] == "Admin Demo" for x in r), r[:2])
    for p in ("overview", "orders", "invoices", "recipes", "products", "stores", "users"):
        code, r = call("GET", "/admin/" + p, token=admin); check(f"Admin {p}", code == 200 and r, r)
    code, r = call("GET", "/admin/overview", token=admin); check("Dashboard: 31 days and two periods", len(r["daily"]) == 31 and len(r["kpis"]) == 2 and len(r["stores"]) == 5, r)
    code, r = call("GET", "/admin/invoices", token=admin); check("Invoices have no gaps", int(r["audit"]["gaps"]) == 0 and r["data"][0]["order_id"] == oid, r["audit"])
    code, r = call("DELETE", "/admin/products/1", token=admin); check("MySQL 1451: product in use", code == 409 and r["mysql_error"] == 1451, r)
    code, r = call("DELETE", "/admin/users/11", token=admin); check("MySQL 1451: user with orders (BR-14)", code == 409 and r["mysql_error"] == 1451, r)
    new_p = {**prod, "product_name": "Temp"}
    code, r = call("POST", "/admin/products", new_p, admin); check("MySQL 1062: duplicate barcode", code == 409 and r["mysql_error"] == 1062, r)
    code, r = call("POST", "/admin/products", {**new_p, "barcode": "1"}, admin); check("Create product", code == 201, r)
    code, r = call("DELETE", f"/admin/products/{r['product_id']}", token=admin); check("Delete unused product", code == 204, r)
    code, r = call("POST", "/admin/users", {"full_name": "P", "email": "q@example.com", "phone": "+900000000076", "password": "secret-pass", "role": "PICKER", "store_id": 999}, admin); check("MySQL 1452: store does not exist", code == 422 and r["mysql_error"] == 1452, r)
    code, r = call("GET", "/admin/users", token=admin); check("KVKK: customers are masked for admins", any(u["full_name"] == "B*** D***" for u in r) and not any(u["full_name"] == "Burak Demo" for u in r), r[:2])
    check("Password hashes never leave the API", "password" not in json.dumps(call("GET", "/admin/users", token=admin)[1]))
    code, r = call("PUT", "/stores/2/inventory/1", {"stock_qty": 12}, picker); check("Picker counts own store", code == 200, r)
    code, r = call("PUT", "/stores/1/inventory/1", {"stock_qty": 12}, picker); check("Picker cannot touch another store", code == 403, r)
    code, r = call("POST", "/admin/users", {"full_name": "P", "email": "p@example.com", "phone": "+900000000077", "password": "secret-pass", "role": "PICKER"}, admin); check("Picker without a store is refused", code == 422, r)
    code, r = call("PATCH", "/admin/users/12", {"role": "CUSTOMER", "is_active": False}, admin); check("Admin deactivates a user", code == 200, r)
    code, r = call("GET", "/me", token=ceren); check("Deactivated user is locked out at once", code == 401, r)
    code, r = call("DELETE", "/me", token=burak); check("Account deletion anonymizes", code == 204 and sql("SELECT full_name FROM yumio.users WHERE user_id=11") == "Deleted user", r)

db = api = None
try:
    quiet = dict(stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    subprocess.run(["mysqld", "--no-defaults", "--initialize-insecure", f"--datadir={TMP/'d'}"], check=True, **quiet)
    db = subprocess.Popen(["mysqld", "--no-defaults", f"--datadir={TMP/'d'}", f"--socket={SOCK}", "--port=3398", "--bind-address=127.0.0.1", "--mysqlx=OFF"], **quiet)
    for _ in range(60):
        if subprocess.run(["mysqladmin", "--no-defaults", "-uroot", "-S", str(SOCK), "ping"], **quiet).returncode == 0: break
        time.sleep(.5)
    sql("".join((DB / f).read_text(encoding="utf-8") for f in ("01_schema_ddl.sql", "02_data_seed.sql")))
    sql("CREATE USER 'yumio'@'%' IDENTIFIED BY 'yumio_dev'; GRANT SELECT,INSERT,UPDATE,DELETE,EXECUTE ON yumio.* TO 'yumio'@'%';")
    env = {**os.environ, "APP_ENV": "local", "APP_KEY": "base64:" + "A" * 43 + "=", "APP_DEBUG": "false", "DB_CONNECTION": "mysql", "DB_HOST": "127.0.0.1",
           "DB_PORT": "3398", "DB_DATABASE": "yumio", "DB_USERNAME": "yumio", "DB_PASSWORD": "yumio_dev", "CACHE_STORE": "array", "SESSION_DRIVER": "array",
           "LOG_CHANNEL": "stderr", "JWT_SECRET": "test-jwt-secret-0123456789abcdef0123", "WEBHOOK_SECRET": SECRET, "PHP_CLI_SERVER_WORKERS": "4"}
    with open(TMP / "api.log", "w") as log:
        api = subprocess.Popen(["php", "-S", "127.0.0.1:8098", "../vendor/laravel/framework/src/Illuminate/Foundation/resources/server.php"],
                               cwd=API / "public", env=env, stdout=log, stderr=log, start_new_session=True)
    for _ in range(40):
        try: call("GET", "/me"); break
        except OSError: time.sleep(.25)
    tests()
    errors = [l for l in (TMP / "api.log").read_text().splitlines() if ".ERROR" in l]
    check("No unexpected server errors", not errors, errors[:3])
    print(f"\n{sum(results)}/{len(results)} passed")
finally:
    if api: os.killpg(api.pid, 15); api.wait()
    if db: db.terminate(); db.wait()
    shutil.rmtree(TMP, ignore_errors=True)
sys.exit(0 if results and all(results) else 1)
