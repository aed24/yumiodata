<?php

namespace App\Http\Controllers;

use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;

class OrderController extends Controller
{
    public function checkout(Request $request)
    {
        $data = $request->validate(['address_id' => 'required|integer']);
        $key = (string) $request->header('Idempotency-Key');
        abort_unless((bool) preg_match('/^[0-9a-f-]{36}$/i', $key), 400, 'A UUID Idempotency-Key header is required.');
        // One retry if InnoDB picks this transaction as a deadlock victim (Assignment 1, 4.2).
        retry(2, fn () => DB::statement('CALL sp_checkout(?,?,?,@order_id)', [$this->user()->user_id, $data['address_id'], $key]),
            50, fn ($e) => ($e->errorInfo[1] ?? 0) === 1213);

        return response()->json($this->find((int) DB::selectOne('SELECT @order_id AS id')->id), 201);
    }

    public function index()
    {
        return DB::select(
            'SELECT t.order_id, t.status, t.total, s.store_name, '.self::iso('o.placed_at', 'placed_at').',
                    (SELECT SUM(quantity) FROM order_items WHERE order_id = o.order_id) AS item_count
             FROM orders o JOIN v_order_totals t ON t.order_id = o.order_id JOIN stores s ON s.store_id = o.store_id
             WHERE o.customer_id = ? ORDER BY o.order_id DESC LIMIT 50', [$this->user()->user_id]);
    }

    public function show(int $id)
    {
        return response()->json($this->find($id));
    }

    public function cancel(int $id)
    {
        DB::statement('CALL sp_cancel_order(?,?)', [$this->user()->user_id, $id]);

        return response()->json($this->find($id));
    }

    /** Called by the payment gateway. The body is signed with HMAC-SHA256. */
    public function webhook(Request $request)
    {
        $expected = hash_hmac('sha256', $request->getContent(), config('yumio.webhook_secret'));
        abort_unless(hash_equals($expected, (string) $request->header('X-Signature')), 401, 'Invalid signature.');
        $this->capture($request->validate([
            'order_id' => 'required|integer', 'amount' => 'required|numeric', 'method' => 'required|in:CARD,WALLET',
            'provider_ref' => 'required|string|max:64', 'card_last4' => 'nullable|digits:4',
        ]));

        return ['received' => true];
    }

    /** Stands in for the real gateway in local development: no card data is taken and no money moves. */
    public function demoPay(Request $request, int $id)
    {
        abort_unless(app()->environment('local'), 404);
        $method = $request->validate(['method' => 'required|in:CARD,WALLET'])['method'];
        $this->capture([
            'order_id' => $id, 'amount' => $this->find($id)->total, 'method' => $method,
            'provider_ref' => "demo-$id", 'card_last4' => $method === 'CARD' ? '4242' : null,
        ]);

        return response()->json($this->find($id));
    }

    private function capture(array $p): void
    {
        DB::statement('CALL sp_capture_payment(?,?,?,?,?)',
            [$p['order_id'], $p['amount'], $p['method'], $p['provider_ref'], $p['card_last4'] ?? null]);
    }

    private function find(int $id): object
    {
        $order = DB::selectOne(
            'SELECT o.order_id, o.status, t.subtotal, t.delivery_fee, t.total, s.store_name, a.label AS address_label,
                    a.address_line, a.district, c.full_name AS courier, p.status AS payment_status, p.method AS payment_method, '
                    .self::iso('o.placed_at', 'placed_at').', '.self::iso('o.payment_deadline', 'payment_deadline').', '
                    .self::iso('o.delivered_at', 'delivered_at').',
                    GREATEST(0, TIMESTAMPDIFF(SECOND, NOW(), o.payment_deadline)) AS seconds_to_pay
             FROM orders o
             JOIN v_order_totals t ON t.order_id = o.order_id
             JOIN stores s ON s.store_id = o.store_id
             JOIN addresses a ON a.address_id = o.address_id
             LEFT JOIN users c ON c.user_id = o.courier_id
             LEFT JOIN payments p ON p.order_id = o.order_id
             WHERE o.order_id = ? AND o.customer_id = ?', [$id, $this->user()->user_id]);
        abort_if(! $order, 404, 'Order not found.');
        $order->items = DB::select(
            'SELECT oi.product_id, p.product_name, p.category, oi.quantity, oi.unit_price, oi.quantity * oi.unit_price AS line_total,
                    oi.source_recipe_id, r.title AS source_recipe
             FROM order_items oi JOIN products p ON p.product_id = oi.product_id
             LEFT JOIN recipes r ON r.recipe_id = oi.source_recipe_id
             WHERE oi.order_id = ? ORDER BY r.title IS NULL, r.title, p.product_name', [$id]);
        $order->history = DB::select(
            "SELECT new_value AS status, ".self::iso('created_at', 'at')." FROM audit_log
             WHERE entity = 'orders' AND entity_id = ? AND action = 'STATUS_CHANGE' ORDER BY log_id", [$id]);

        return $order;
    }
}
