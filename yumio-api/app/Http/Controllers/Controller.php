<?php

namespace App\Http\Controllers;

use Illuminate\Support\Facades\DB;

abstract class Controller
{
    protected function user(): object
    {
        return request()->attributes->get('user');
    }

    /** SQL fragment: a timestamp column as ISO 8601 in Istanbul time (the connection time zone). */
    protected static function iso(string $column, string $alias): string
    {
        return "DATE_FORMAT($column, '%Y-%m-%dT%T+03:00') AS $alias";
    }

    /** BR-01: the active store that serves one of the user's own addresses. */
    protected function servingStore(?int $addressId): ?object
    {
        return $addressId === null ? null : DB::selectOne(
            'SELECT s.store_id, s.store_name, s.district FROM addresses a
             JOIN stores s ON s.district = a.district AND s.is_active
             WHERE a.address_id = ? AND a.user_id = ?',
            [$addressId, $this->user()->user_id]
        );
    }

    protected static function marks(array $values): string
    {
        return implode(',', array_fill(0, count($values), '?'));
    }
}
