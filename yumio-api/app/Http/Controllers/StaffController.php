<?php

namespace App\Http\Controllers;

use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;

class StaffController extends Controller
{
    /** Picker: paid orders of the store. Courier: packed orders and their own deliveries. */
    public function orders()
    {
        $user = $this->user();
        [$where, $args] = $user->role === 'PICKER'
            ? ["o.status IN ('CONFIRMED','PICKING')", []]
            : ["(o.status = 'PICKING' OR (o.status = 'OUT_FOR_DELIVERY' AND o.courier_id = ?))", [$user->user_id]];
        $orders = DB::select(
            'SELECT o.order_id, o.status, u.full_name AS customer, u.phone, a.address_line, a.district, '
                .self::iso('o.placed_at', 'placed_at')."
             FROM orders o JOIN users u ON u.user_id = o.customer_id JOIN addresses a ON a.address_id = o.address_id
             WHERE o.store_id = ? AND $where ORDER BY o.placed_at", [$user->store_id, ...$args]);
        if (! $orders) {
            return [];
        }
        $items = DB::select(
            'SELECT oi.order_id, p.product_name, p.category, oi.quantity FROM order_items oi
             JOIN products p ON p.product_id = oi.product_id
             WHERE oi.order_id IN ('.self::marks($orders).') ORDER BY p.category, p.product_name', array_column($orders, 'order_id'));
        foreach ($orders as $order) {
            $order->items = array_values(array_filter($items, fn ($i) => $i->order_id === $order->order_id));
            if ($user->role === 'PICKER') { // data minimization: pickers do not need contact details
                unset($order->phone, $order->address_line);
            }
        }

        return $orders;
    }

    public function advance(Request $request, int $id)
    {
        $data = $request->validate(['status' => 'required|in:PICKING,OUT_FOR_DELIVERY,DELIVERED']);
        DB::statement('CALL sp_advance_order(?,?,?)', [$this->user()->user_id, $id, $data['status']]);

        return ['message' => 'Order updated.'];
    }
}
