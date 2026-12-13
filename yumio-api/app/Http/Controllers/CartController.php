<?php

namespace App\Http\Controllers;

use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;

class CartController extends Controller
{
    public function show(Request $request)
    {
        $store = $this->servingStore($request->integer('address_id') ?: null);
        $lines = DB::select(
            'SELECT ci.product_id, p.product_name, p.category, p.pack_size, p.pack_unit, p.price, ci.quantity,
                    ci.quantity * p.price AS line_total, r.title AS source_recipe,
                    IF(p.is_active, COALESCE(i.stock_qty, 0), 0) AS stock_qty
             FROM cart_items ci
             JOIN products p ON p.product_id = ci.product_id
             LEFT JOIN recipes r ON r.recipe_id = ci.source_recipe_id
             LEFT JOIN inventory i ON i.product_id = ci.product_id AND i.store_id = ?
             WHERE ci.user_id = ? ORDER BY r.title IS NULL, r.title, p.product_name',
            [$store?->store_id, $this->user()->user_id]
        );
        $subtotal = round(array_sum(array_column($lines, 'line_total')), 2);
        $fee = $subtotal > 0 && $subtotal < config('yumio.free_delivery_from') ? config('yumio.delivery_fee') : 0.0;

        return [
            'store' => $store, 'lines' => $lines, 'subtotal' => $subtotal, 'delivery_fee' => $fee,
            'total' => round($subtotal + $fee, 2),
            'min_basket' => config('yumio.min_basket'), 'free_delivery_from' => config('yumio.free_delivery_from'),
        ];
    }

    /** BR-04 one-tap add. */
    public function addRecipe(Request $request, int $id)
    {
        $data = $request->validate(['address_id' => 'required|integer', 'servings' => 'required|integer|between:1,12']);

        return ['ingredients' => DB::select('CALL sp_add_recipe_to_cart(?,?,?,?)',
            [$this->user()->user_id, $data['address_id'], $id, $data['servings']])];
    }

    public function setQuantity(Request $request, int $productId)
    {
        $data = $request->validate(['quantity' => 'required|integer']);
        abort_unless(DB::selectOne('SELECT 1 FROM products WHERE product_id = ? AND is_active', [$productId]), 404, 'Product not found.');
        if ($data['quantity'] < 1 || $data['quantity'] > 10) { // also a CHECK constraint
            return response()->json(['message' => 'Quantity must be between 1 and 10.', 'rule' => 'BR-05'], 422);
        }
        DB::insert('INSERT INTO cart_items (user_id, product_id, quantity) VALUES (?,?,?) AS n
                    ON DUPLICATE KEY UPDATE quantity = n.quantity',
            [$this->user()->user_id, $productId, $data['quantity']]);

        return $this->show($request);
    }

    public function remove(Request $request, int $productId)
    {
        DB::delete('DELETE FROM cart_items WHERE user_id = ? AND product_id = ?', [$this->user()->user_id, $productId]);

        return $this->show($request);
    }

    public function clear(Request $request)
    {
        DB::delete('DELETE FROM cart_items WHERE user_id = ?', [$this->user()->user_id]);

        return $this->show($request);
    }
}
