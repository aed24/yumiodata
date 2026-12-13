<?php

namespace App\Http\Controllers;

use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Hash;

class AdminController extends Controller
{
    private const CATEGORIES = 'PRODUCE,DAIRY,MEAT,DRY_GOODS,SPICES,BEVERAGE,FROZEN,OTHER';

    /** Live dashboard. Everything is read from the MySQL views on each request. */
    public function overview()
    {
        return [
            'kpis' => DB::select(
                'SELECT IF(o.placed_at >= CURDATE() - INTERVAL 30 DAY, "now", "before") AS period, COUNT(*) AS orders,
                        SUM(t.total) AS revenue, ROUND(AVG(t.total), 2) AS avg_order,
                        ROUND(AVG(TIMESTAMPDIFF(MINUTE, o.placed_at, o.delivered_at)), 1) AS avg_minutes
                 FROM orders o JOIN v_order_totals t ON t.order_id = o.order_id
                 WHERE o.status = "DELIVERED" AND o.placed_at >= CURDATE() - INTERVAL 60 DAY GROUP BY period'),
            'daily' => DB::select(
                'WITH RECURSIVE calendar AS (
                     SELECT CURDATE() - INTERVAL 30 DAY AS day
                     UNION ALL SELECT day + INTERVAL 1 DAY FROM calendar WHERE day < CURDATE())
                 SELECT c.day, COALESCE(v.orders, 0) AS orders, COALESCE(v.revenue, 0) AS revenue
                 FROM calendar c LEFT JOIN v_daily_sales v ON v.sales_date = c.day ORDER BY c.day'),
            'hourly' => DB::select('SELECT * FROM v_hourly_orders ORDER BY hour_of_day'),
            'stores' => DB::select('SELECT * FROM v_store_performance WHERE is_active ORDER BY revenue DESC'),
            'creators' => DB::select('SELECT creator, delivered_sales, earnings FROM v_creator_earnings ORDER BY earnings DESC LIMIT 10'),
            'active_orders' => DB::select(
                "SELECT status, COUNT(*) AS orders FROM orders
                 WHERE status IN ('PENDING_PAYMENT','CONFIRMED','PICKING','OUT_FOR_DELIVERY') GROUP BY status ORDER BY status"),
            'pending_recipes' => DB::selectOne("SELECT COUNT(*) AS n FROM recipes WHERE status = 'PENDING_REVIEW'")->n,
            'sold_out' => DB::select(
                'SELECT s.store_name, p.product_name FROM inventory i JOIN stores s ON s.store_id = i.store_id AND s.is_active
                 JOIN products p ON p.product_id = i.product_id AND p.is_active WHERE i.stock_qty = 0 ORDER BY 1, 2 LIMIT 50'),
        ];
    }

    public function invoices()
    {
        return [
            'audit' => DB::selectOne('SELECT COUNT(*) AS invoices, COALESCE(MAX(seq_no), 0) - COUNT(*) AS gaps FROM invoices WHERE invoice_year = YEAR(CURDATE())'),
            'data' => DB::select('SELECT invoice_no, order_id, '.self::iso('issued_at', 'issued_at').', subtotal, delivery_fee, vat_included, total
                                  FROM v_invoices ORDER BY invoice_year DESC, seq_no DESC LIMIT 200'),
        ];
    }

    /** Physical delete. MySQL refuses it (1451) while other rows point to the record. */
    public function destroy(string $type, int $id)
    {
        abort_if($type === 'users' && $id === $this->user()->user_id, 409, 'You cannot delete your own account here.');
        [$table, $key] = ['products' => ['products', 'product_id'], 'stores' => ['stores', 'store_id'], 'users' => ['users', 'user_id']][$type];
        abort_unless(DB::delete("DELETE FROM $table WHERE $key = ?", [$id]), 404, 'This record does not exist any more.');

        return response()->noContent();
    }

    public function orders()
    {
        return DB::select(
            'SELECT o.order_id, COALESCE(m.full_name, u.full_name) AS customer, s.store_name, t.status, t.total, p.status AS payment_status, '
                .self::iso('o.placed_at', 'placed_at').'
             FROM orders o JOIN v_order_totals t ON t.order_id = o.order_id
             JOIN users u ON u.user_id = o.customer_id JOIN stores s ON s.store_id = o.store_id
             LEFT JOIN v_customers_masked m ON m.user_id = o.customer_id
             LEFT JOIN payments p ON p.order_id = o.order_id ORDER BY o.order_id DESC LIMIT 200');
    }

    public function recipes()
    {
        $recipes = DB::select(
            "SELECT r.recipe_id, r.title, r.description, r.video_url, r.servings, r.prep_minutes, r.status, u.full_name AS creator
             FROM recipes r JOIN users u ON u.user_id = r.creator_id WHERE r.status <> 'DRAFT'
             ORDER BY r.status = 'PENDING_REVIEW' DESC, r.recipe_id DESC LIMIT 200");
        $ingredients = DB::select(
            'SELECT ri.recipe_id, ri.display_text, p.product_name FROM recipe_ingredients ri
             JOIN products p ON p.product_id = ri.product_id ORDER BY ri.recipe_id, ri.sort_order');
        foreach ($recipes as $recipe) {
            $recipe->ingredients = array_values(array_filter($ingredients, fn ($i) => $i->recipe_id === $recipe->recipe_id));
        }

        return $recipes;
    }

    public function moderate(Request $request, int $id)
    {
        $status = $request->validate(['status' => 'required|in:APPROVED,REJECTED'])['status'];
        // An approved recipe can still be taken down later.
        $from = $status === 'APPROVED' ? "'PENDING_REVIEW'" : "'PENDING_REVIEW','APPROVED'";
        abort_unless(DB::update("UPDATE recipes SET status = ? WHERE recipe_id = ? AND status IN ($from)", [$status, $id]),
            409, 'The recipe is no longer waiting for review.');

        return ['status' => $status];
    }

    public function products()
    {
        return DB::select('SELECT * FROM products ORDER BY product_name');
    }

    public function saveProduct(Request $request, ?int $id = null)
    {
        $d = $request->validate([
            'barcode' => 'required|string|max:14', 'product_name' => 'required|string|max:120',
            'category' => 'required|in:'.self::CATEGORIES, 'pack_size' => 'required|numeric|gt:0|max:999999',
            'pack_unit' => 'required|in:g,ml,pcs', 'price' => 'required|numeric|max:99999999', 'is_active' => 'required|boolean',
        ]);
        $values = [$d['barcode'], $d['product_name'], $d['category'], $d['pack_size'], $d['pack_unit'], $d['price'], $d['is_active']];
        if ($id) {
            DB::update('UPDATE products SET barcode=?, product_name=?, category=?, pack_size=?, pack_unit=?, price=?, is_active=? WHERE product_id=?', [...$values, $id]);

            return ['product_id' => $id];
        }
        DB::insert('INSERT INTO products (barcode, product_name, category, pack_size, pack_unit, price, is_active) VALUES (?,?,?,?,?,?,?)', $values);

        return response()->json(['product_id' => (int) DB::getPdo()->lastInsertId()], 201);
    }

    public function inventory(int $storeId)
    {
        $this->ownStore($storeId);

        return DB::select(
            'SELECT p.product_id, p.product_name, p.category, COALESCE(i.stock_qty, 0) AS stock_qty
             FROM products p LEFT JOIN inventory i ON i.product_id = p.product_id AND i.store_id = ?
             WHERE p.is_active ORDER BY p.category, p.product_name', [$storeId]);
    }

    public function setStock(Request $request, int $storeId, int $productId)
    {
        $this->ownStore($storeId);
        $qty = $request->validate(['stock_qty' => 'required|integer|between:0,100000'])['stock_qty'];
        DB::insert('INSERT INTO inventory (store_id, product_id, stock_qty) VALUES (?,?,?) AS n ON DUPLICATE KEY UPDATE stock_qty = n.stock_qty',
            [$storeId, $productId, $qty]);

        return ['stock_qty' => $qty];
    }

    public function stores()
    {
        return DB::select('SELECT * FROM stores ORDER BY store_name');
    }

    public function saveStore(Request $request, ?int $id = null)
    {
        $d = $request->validate([
            'store_name' => 'required|string|max:100', 'district' => 'required|string|max:50',
            'address_line' => 'required|string|max:255', 'is_active' => 'required|boolean',
        ]);
        $values = [$d['store_name'], $d['district'], $d['address_line'], $d['is_active']];
        if ($id) {
            DB::update('UPDATE stores SET store_name=?, district=?, address_line=?, is_active=? WHERE store_id=?', [...$values, $id]);

            return ['store_id' => $id];
        }
        DB::insert('INSERT INTO stores (store_name, district, address_line, is_active) VALUES (?,?,?,?)', $values);

        return response()->json(['store_id' => (int) DB::getPdo()->lastInsertId()], 201);
    }

    /** Customers are masked (KVKK); staff and creators are shown in full. */
    public function users()
    {
        return DB::select(
            'SELECT u.user_id, COALESCE(m.full_name, u.full_name) AS full_name, COALESCE(m.email, u.email) AS email,
                    u.role, u.store_id, s.store_name, u.is_active
             FROM users u LEFT JOIN v_customers_masked m ON m.user_id = u.user_id LEFT JOIN stores s ON s.store_id = u.store_id ORDER BY u.user_id DESC LIMIT 500');
    }

    public function createUser(Request $request)
    {
        $d = $request->validate([
            'full_name' => 'required|string|max:100', 'email' => 'required|email|max:150',
            'phone' => ['required', 'regex:/^\+?[0-9]{10,15}$/'], 'password' => 'required|string|min:8|max:72',
            'role' => 'required|in:CUSTOMER,CREATOR,PICKER,COURIER,ADMIN', 'store_id' => 'nullable|integer',
        ]);
        DB::insert('INSERT INTO users (full_name, email, phone, password_hash, role, store_id) VALUES (?,?,?,?,?,?)',
            [$d['full_name'], $d['email'], $d['phone'], Hash::make($d['password']), $d['role'], $d['store_id'] ?? null]);

        return response()->json(['user_id' => (int) DB::getPdo()->lastInsertId()], 201);
    }

    public function updateUser(Request $request, int $id)
    {
        abort_if($id === $this->user()->user_id, 409, 'You cannot change your own role or status.');
        $d = $request->validate([
            'role' => 'required|in:CUSTOMER,CREATOR,PICKER,COURIER,ADMIN', 'store_id' => 'nullable|integer', 'is_active' => 'required|boolean',
        ]);
        DB::update('UPDATE users SET role = ?, store_id = ?, is_active = ? WHERE user_id = ?',
            [$d['role'], $d['store_id'] ?? null, $d['is_active'], $id]);

        return ['user_id' => $id];
    }

    public function audit()
    {
        return DB::select(
            "SELECT l.log_id, COALESCE(m.full_name, u.full_name, 'System') AS actor, l.action, l.entity, l.entity_id, l.old_value, l.new_value, "
                .self::iso('l.created_at', 'created_at').'
             FROM audit_log l LEFT JOIN users u ON u.user_id = l.actor_id LEFT JOIN v_customers_masked m ON m.user_id = l.actor_id ORDER BY l.log_id DESC LIMIT 200');
    }

    private function ownStore(int $storeId): void
    {
        $user = $this->user();
        abort_unless($user->role === 'ADMIN' || $user->store_id === $storeId, 403, 'This is not your store.');
    }
}
