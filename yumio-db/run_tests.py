#!/usr/bin/env python3
"""Yumio tests. Starts its own throw-away MySQL server; never touches existing databases.
Usage: python3 run_tests.py      (needs mysqld, mysql and mysqladmin on PATH)"""
import pathlib, shutil, subprocess, sys, tempfile, time

HERE = pathlib.Path(__file__).resolve().parent
TMP = pathlib.Path(tempfile.mkdtemp(prefix="yumio", dir="/tmp"))
SOCK = TMP / "s.sock"
CLIENT = ["mysql", "--no-defaults", "--default-character-set=utf8mb4", "-uroot", "-S", str(SOCK), "-N", "-B",
          "--init-command=SET sql_safe_updates=1"]  # same as the MySQL Workbench default
results = []

def sql(q, db="yumio"):
    r = subprocess.run(CLIENT + ([db] if db else []), input=q, text=True, capture_output=True)
    return r.stdout.strip(), r.stderr.strip()

def ok(q):
    out, err = sql(q)
    if err:
        raise RuntimeError(f"{err}\n{q}")
    return out

def check(name, passed, detail=""):
    results.append(passed)
    print(("PASS  " if passed else "FAIL  ") + name + ("" if passed else f"   -> {detail}"))

def eq(name, q, want):
    got = ok(q)
    check(name, got == want, f"got {got!r}, want {want!r}")

def fails(name, q, text):
    _, err = sql(q)
    check(name, text in err, f"expected {text!r}, got {err!r}")

def race(*queries):
    ps = [subprocess.Popen(CLIENT + ["yumio"], stdin=subprocess.PIPE, stdout=subprocess.PIPE,
                           stderr=subprocess.PIPE, text=True) for _ in queries]
    for p, q in zip(ps, queries):
        p.stdin.write(q); p.stdin.flush()
    for p in ps:
        p.stdin.close()
    out = [(p.stdout.read().strip(), p.stderr.read().strip()) for p in ps]
    for p in ps:
        p.wait()
    return out

def cart(user, items):
    ok(f"DELETE FROM cart_items WHERE user_id={user};" + "".join(
        f"INSERT INTO cart_items (user_id,product_id,quantity,source_recipe_id) VALUES ({user},{p},{q},{r});"
        for p, q, r in items))

def order(user, addr, items):
    cart(user, items)
    return ok(f"CALL sp_checkout({user},{addr},UUID(),@o); SELECT @o;")

def pay(o):
    ok(f"SELECT total INTO @t FROM v_order_totals WHERE order_id={o}; CALL sp_capture_payment({o},@t,'CARD','ref-{o}','4242');")

def stock(store, product):
    return int(ok(f"SELECT stock_qty FROM inventory WHERE store_id={store} AND product_id={product}"))

def tests():
    N = "NULL"
    eq("Schema: 15 tables", "SELECT COUNT(*) FROM information_schema.tables WHERE table_schema='yumio' AND table_type='BASE TABLE'", "15")
    eq("Schema: 24 relationships", "SELECT COUNT(*) FROM information_schema.referential_constraints WHERE constraint_schema='yumio'", "24")

    # BR-01
    cart(13, [(7, 1, N)])
    fails("BR-01 inactive store district is refused", "CALL sp_checkout(13,6,UUID(),@o)", "BR-01")
    fails("BR-01 someone else's address is refused", "CALL sp_checkout(13,1,UUID(),@o)", "BR-01")
    # BR-02 / BR-03
    cart(11, [(6, 4, N)])
    before = ok("SELECT COUNT(*) FROM orders")
    fails("TC-01 / BR-02 basket below 150 TRY is refused", "CALL sp_checkout(11,2,UUID(),@o)", "BR-02")
    eq("TC-01 no orders row was created", "SELECT COUNT(*) FROM orders", before)
    o = order(11, 2, [(7, 1, N)])
    eq("BR-03 fee is 29.90 below 400 TRY", f"SELECT delivery_fee FROM orders WHERE order_id={o}", "29.90")
    o = order(11, 2, [(7, 2, N)])
    eq("BR-03 delivery is free from 400 TRY", f"SELECT delivery_fee FROM orders WHERE order_id={o}", "0.00")

    # BR-04
    cart(10, [])
    out = ok("CALL sp_add_recipe_to_cart(10,1,1,2)")
    check("TC-06 / BR-04 sold-out cream is substituted", "SUBSTITUTED\tCooking Cream" in out, out)
    cart(13, [])
    out = ok("CALL sp_add_recipe_to_cart(13,4,1,5)")
    check("TC-06 / BR-04 no substitute: skipped and reported", "2 cloves garlic\tSKIPPED" in out, out)
    eq("BR-04 200 g x 5/2 servings = 2 packs of 250 g", "SELECT quantity FROM cart_items WHERE user_id=13 AND product_id=1", "2")
    eq("BR-04 200 ml x 5/2 servings = 3 packs (rounded up)", "SELECT quantity FROM cart_items WHERE user_id=13 AND product_id=2", "3")
    eq("BR-04 cart lines remember the recipe", "SELECT COUNT(*) FROM cart_items WHERE user_id=13 AND source_recipe_id=1", "4")
    ok("UPDATE products SET is_active=FALSE WHERE product_id=2")
    cart(13, [])
    out = ok("CALL sp_add_recipe_to_cart(13,4,1,2)")
    check("BR-04 deactivated product is substituted", "SUBSTITUTED\tCooking Cream" in out, out)
    ok("UPDATE products SET is_active=TRUE WHERE product_id=2")

    # BR-05
    cart(11, [(7, 1, N)])
    fails("TC-05 / BR-05 quantity 11 is refused", "UPDATE cart_items SET quantity=11 WHERE user_id=11", "ck_cart_quantity")
    ok("INSERT INTO products (barcode,product_name,category,pack_size,pack_unit,price) WITH RECURSIVE n AS (SELECT 1 i UNION ALL SELECT i+1 FROM n WHERE i<41) SELECT CONCAT('T',i),CONCAT('Test ',i),'OTHER',1,'pcs',5 FROM n;"
       "DELETE FROM cart_items WHERE user_id=11;"
       "INSERT INTO cart_items (user_id,product_id,quantity) SELECT 11,product_id,1 FROM products WHERE barcode LIKE 'T%' ORDER BY product_id LIMIT 40")
    fails("BR-05 41st distinct product is refused", "INSERT INTO cart_items (user_id,product_id,quantity) SELECT 11,product_id,1 FROM products WHERE barcode='T41'", "BR-05")

    # BR-06
    s = stock(2, 7)
    o = order(11, 2, [(7, 3, N)])
    check("BR-06 checkout reserves stock", stock(2, 7) == s - 3)
    ok(f"UPDATE orders SET placed_at=NOW()-INTERVAL 20 MINUTE, payment_deadline=NOW()-INTERVAL 10 MINUTE WHERE order_id={o}")
    pay(o)
    eq("BR-06 late payment is refunded, order not confirmed", f"SELECT p.status, o.status='CONFIRMED' FROM payments p JOIN orders o USING(order_id) WHERE order_id={o}", "REFUNDED\t0")
    ok("CALL sp_expire_orders()")
    eq("BR-06 unpaid order expires", f"SELECT status FROM orders WHERE order_id={o}", "EXPIRED")
    check("BR-06 expiry returns stock", stock(2, 7) == s)

    # BR-07 / BR-08
    o = order(11, 2, [(7, 2, N)])
    fails("BR-07 skipping states is refused", f"UPDATE orders SET status='DELIVERED' WHERE order_id={o}", "BR-07")
    fails("Payment with a wrong amount is refused", f"CALL sp_capture_payment({o},1.00,'CARD','bad','4242')", "does not match")
    pay(o); pay(o)
    eq("Duplicate webhook keeps one payment", f"SELECT COUNT(*),MAX(status) FROM payments WHERE order_id={o}", "1\tCAPTURED")
    fails("BR-07 picker of another store is refused", f"CALL sp_advance_order(4,{o},'PICKING')", "BR-07")
    ok(f"CALL sp_cancel_order(11,{o})")
    eq("BR-08 cancel refunds the payment", f"SELECT o.status,p.status FROM orders o JOIN payments p USING(order_id) WHERE order_id={o}", "CANCELLED\tREFUNDED")
    check("BR-08 cancel returns stock", stock(2, 7) == s)
    o = order(11, 2, [(7, 1, N)]); pay(o)
    ok(f"CALL sp_advance_order(6,{o},'PICKING')")
    fails("TC-02 / BR-08 cancel after picking is refused", f"CALL sp_cancel_order(11,{o})", "BR-08")
    eq("TC-02 status stays PICKING", f"SELECT status FROM orders WHERE order_id={o}", "PICKING")

    # BR-09
    ok("SET @app_user_id=1; UPDATE products SET price=230 WHERE product_id=7")
    eq("TC-03 / BR-09 old order keeps its price", f"SELECT unit_price FROM order_items WHERE order_id={o}", "219.00")
    fails("BR-09 order line cannot be edited", f"UPDATE order_items SET unit_price=1 WHERE order_id={o}", "BR-09")
    eq("Audit: price change records who and what", "SELECT actor_id,old_value,new_value FROM audit_log WHERE entity='products' AND entity_id=7 ORDER BY log_id DESC LIMIT 1", "1\t219.00\t230.00")

    # BR-10
    fails("BR-10 recipe with 2 ingredients cannot be submitted", "UPDATE recipes SET status='PENDING_REVIEW' WHERE recipe_id=5", "BR-10")
    fails("BR-10 13 servings is refused", "UPDATE recipes SET servings=13 WHERE recipe_id=5", "ck_recipes_servings")
    fails("BR-10 draft recipe cannot be added to a cart", "CALL sp_add_recipe_to_cart(10,1,5,2)", "BR-10")

    # BR-11 / BR-12
    eq("BR-11 earnings = 3% of delivered sales", "SELECT COUNT(*) FROM v_creator_earnings v WHERE earnings <> (SELECT ROUND(0.03*SUM(oi.quantity*oi.unit_price),2) FROM order_items oi JOIN orders o USING(order_id) JOIN recipes r ON r.recipe_id=oi.source_recipe_id WHERE o.status='DELIVERED' AND r.creator_id=v.creator_id)", "0")
    fails("TC-04 / BR-12 second rating is refused", "INSERT INTO recipe_ratings (recipe_id,customer_id,score) VALUES (1,10,4)", "uq_ratings_once")
    fails("BR-12 rating without a delivered order is refused", "INSERT INTO recipe_ratings (recipe_id,customer_id,score) VALUES (1,12,5)", "BR-12")
    fails("BR-12 cancelled order does not allow a rating", "INSERT INTO recipe_ratings (recipe_id,customer_id,score) VALUES (4,12,5)", "BR-12")
    fails("BR-12 score 6 is refused", "INSERT INTO recipe_ratings (recipe_id,customer_id,score) VALUES (2,11,6)", "ck_ratings_score")

    # BR-13 / BR-14
    fails("BR-13 price 0 is refused", "UPDATE products SET price=0 WHERE product_id=1", "ck_products_price")
    fails("BR-13 negative stock is refused", "UPDATE inventory SET stock_qty=-1 WHERE store_id=1 AND product_id=1", "ck_inventory_stock")
    fails("BR-14 user with orders cannot be deleted", "DELETE FROM users WHERE user_id=11", "foreign key constraint fails")
    fails("BR-14 active order blocks anonymization", "CALL sp_anonymize_user(11)", "BR-14")
    ok("CALL sp_anonymize_user(10)")
    eq("KVKK: personal data erased, orders kept", "SELECT full_name,is_active,(SELECT COUNT(*) FROM orders WHERE customer_id=10),(SELECT GROUP_CONCAT(address_line) FROM addresses WHERE user_id=10) FROM users WHERE user_id=10", "Deleted user\t0\t2\tDeleted")

    # Seed quality
    eq("Seed: no delivered order breaks BR-02 or BR-03", "SELECT COUNT(*) FROM v_order_totals WHERE subtotal<150 OR delivery_fee<>IF(subtotal<400,29.90,0)", "0")
    eq("Seed: every store matches its delivery district (BR-01)", "SELECT COUNT(*) FROM orders o JOIN addresses a USING(address_id) JOIN stores s ON s.store_id=o.store_id WHERE a.district<>s.district", "0")
    eq("Seed: payments equal order totals", "SELECT COUNT(*) FROM payments p JOIN v_order_totals t USING(order_id) WHERE p.amount<>t.total", "0")

    # Invoices
    gaps = "SELECT MAX(seq_no)-COUNT(*), (SELECT last_no FROM invoice_counters)-MAX(seq_no) FROM invoices"
    eq("Invoice: numbers have no gaps", gaps, "0\t0")
    fails("Invoice: cannot be deleted", "DELETE FROM invoices WHERE invoice_year>0 AND seq_no=1", "cannot be deleted")
    o = order(12, 3, [(7, 1, N)]); pay(o)
    ok(f"UPDATE orders SET placed_at=NOW()-INTERVAL 5 MINUTE WHERE order_id={o}; CALL sp_advance_order(6,{o},'PICKING'); CALL sp_advance_order(7,{o},'OUT_FOR_DELIVERY')")
    ok(f"START TRANSACTION; CALL sp_advance_order(7,{o},'DELIVERED'); ROLLBACK;")
    eq("Invoice: a rolled back delivery uses no number", gaps, "0\t0")
    ok(f"CALL sp_advance_order(7,{o},'DELIVERED')")
    eq("Invoice: delivery issues the next number", f"SELECT (SELECT seq_no FROM invoices WHERE order_id={o})=(SELECT last_no FROM invoice_counters)", "1")
    eq("KVKK: masked view hides name, e-mail and phone", "SELECT full_name,email,phone FROM v_customers_masked WHERE user_id=12", "C*** D***\tc***@example.com\t+90 *** *** 12")

    # Concurrency
    bad = []
    for n in range(20):
        ok("UPDATE inventory SET stock_qty=1 WHERE store_id=2 AND product_id=7")
        cart(11, [(7, 1, N)]); cart(12, [(7, 1, N)])
        r = race("CALL sp_checkout(11,2,UUID(),@o); SELECT @o;", "CALL sp_checkout(12,3,UUID(),@o); SELECT @o;")
        wins = sum(1 for out, err in r if out and not err)
        if wins != 1 or stock(2, 7) != 0 or not any("BR-06" in e for _, e in r):
            bad.append((n, r))
    check("Race: last unit, 2 buyers x20 -> exactly one wins", not bad, bad[:1])
    bad = []
    ok("UPDATE inventory SET stock_qty=50 WHERE store_id=2 AND product_id=7")
    for n in range(20):
        cart(12, [(7, 1, N)])
        q = f"CALL sp_checkout(12,3,'double-tap-{n}',@o); SELECT @o;"
        r = race(q, q)
        if r[0][1] or r[1][1] or r[0][0] != r[1][0]:
            bad.append((n, r))
    check("Race: double tap x20 -> same single order", not bad and stock(2, 7) == 30, bad[:1])
    bad = []
    for n in range(20):
        o = order(12, 3, [(7, 1, N)]); pay(o)
        s = stock(2, 7)
        r = race(f"CALL sp_cancel_order(12,{o})", f"CALL sp_advance_order(6,{o},'PICKING')")
        st = ok(f"SELECT status FROM orders WHERE order_id={o}")
        if sum(1 for _, e in r if not e) != 1 or stock(2, 7) != s + (st == "CANCELLED"):
            bad.append((n, st, r))
    check("Race: cancel vs. picking x20 -> exactly one wins", not bad, bad[:1])

server = None
try:
    subprocess.run(["mysqld", "--no-defaults", "--initialize-insecure", f"--datadir={TMP/'data'}"], check=True, capture_output=True)
    # Event scheduler off: the tests call sp_expire_orders() themselves.
    server = subprocess.Popen(["mysqld", "--no-defaults", f"--datadir={TMP/'data'}", f"--socket={SOCK}", "--skip-networking",
                               "--mysqlx=OFF", "--event-scheduler=OFF"], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    for _ in range(60):
        if subprocess.run(["mysqladmin", "--no-defaults", "-uroot", "-S", str(SOCK), "ping"], capture_output=True).returncode == 0:
            break
        time.sleep(0.5)
    for f in ("01_schema_ddl.sql", "02_data_seed.sql", "03_business_queries.sql"):
        _, err = sql((HERE / f).read_text(encoding="utf-8"), db=None)
        if err:
            sys.exit(f"{f}: {err}")
    tests()
    print(f"\n{sum(results)}/{len(results)} passed")
finally:
    if server:
        server.terminate(); server.wait()
    shutil.rmtree(TMP, ignore_errors=True)
sys.exit(0 if results and all(results) else 1)
