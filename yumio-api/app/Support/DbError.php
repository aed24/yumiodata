<?php

namespace App\Support;

use Illuminate\Database\QueryException;
use Illuminate\Http\JsonResponse;

class DbError
{
    private const CONSTRAINTS = [
        'ck_cart_quantity' => ['BR-05', 'Quantity must be between 1 and 10.'],
        'ck_recipes_servings' => ['BR-10', 'Servings must be between 1 and 12.'],
        'ck_recipes_duration' => ['BR-10', 'The video must be 5 to 180 seconds long.'],
        'ck_products_price' => ['BR-13', 'Price must be greater than zero.'],
        'ck_inventory_stock' => ['BR-13', 'Stock cannot be negative.'],
        'ck_ratings_score' => ['BR-12', 'Score must be between 1 and 5.'],
        'ck_users_role_store' => [null, 'Pickers and couriers need a store; other roles cannot have one.'],
        'ck_ri_substitute' => ['BR-04', 'A product cannot be its own substitute.'],
        'uq_ratings_once' => ['BR-12', 'You have already rated this recipe.'],
        'uq_users_email' => [null, 'This email is already registered.'],
        'uq_users_phone' => [null, 'This phone number is already registered.'],
        'uq_products_barcode' => [null, 'This barcode is already in the catalogue.'],
        'uq_stores_district' => ['BR-01', 'This district already has a store.'],
        'uq_stores_name' => [null, 'This store name is already taken.'],
        'uq_orders_idempotency' => [null, 'This checkout was already used by another order.'],
    ];

    public static function toResponse(QueryException $e): ?JsonResponse
    {
        [$state, $code, $text] = array_pad($e->errorInfo ?? [], 3, '');

        if ($state === '45000') { // SIGNAL raised by a trigger or procedure: "BR-02: message"
            preg_match('/^(?:(BR-\d+): )?(.*)$/s', $text, $m);

            return self::json($m[1] ?: null, ucfirst($m[2]).'.', 422, 1644);
        }
        foreach (self::CONSTRAINTS as $name => [$rule, $message]) {
            if (str_contains($text, $name)) {
                return self::json($rule, $message, $code === 1062 ? 409 : 422, (int) $code);
            }
        }

        return match ((int) $code) {
            1451 => self::json(null, 'Other records still use this one, so it cannot be deleted. Deactivate it instead.', 409, 1451),
            1452 => self::json(null, 'A record you selected does not exist any more. Reload and choose again.', 422, 1452),
            1205, 1213 => self::json(null, 'The store is busy. Please try again.', 503, (int) $code),
            default => null,
        };
    }

    private static function json(?string $rule, string $message, int $status, int $mysqlError): JsonResponse
    {
        return response()->json(['message' => $message, 'rule' => $rule, 'mysql_error' => $mysqlError], $status);
    }
}
