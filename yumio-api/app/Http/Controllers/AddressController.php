<?php

namespace App\Http\Controllers;

use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;

class AddressController extends Controller
{
    public function index()
    {
        return DB::select(
            'SELECT a.address_id, a.label, a.district, a.address_line, a.latitude, a.longitude, s.store_name
             FROM addresses a LEFT JOIN stores s ON s.district = a.district AND s.is_active
             WHERE a.user_id = ? ORDER BY a.address_id', [$this->user()->user_id]);
    }

    public function store(Request $request)
    {
        DB::insert('INSERT INTO addresses (label, district, address_line, latitude, longitude, user_id) VALUES (?,?,?,?,?,?)',
            [...$this->input($request), $this->user()->user_id]);

        return response()->json(['address_id' => (int) DB::getPdo()->lastInsertId()], 201);
    }

    public function update(Request $request, int $id)
    {
        $this->owned($id);
        DB::update('UPDATE addresses SET label = ?, district = ?, address_line = ?, latitude = ?, longitude = ? WHERE address_id = ?',
            [...$this->input($request), $id]);

        return ['message' => 'Address saved.'];
    }

    public function destroy(int $id)
    {
        $this->owned($id);
        abort_if((bool) DB::selectOne('SELECT 1 FROM orders WHERE address_id = ? LIMIT 1', [$id]), 409,
            'This address belongs to a past order and cannot be deleted.');
        DB::delete('DELETE FROM addresses WHERE address_id = ?', [$id]);

        return response()->noContent();
    }

    private function owned(int $id): void
    {
        abort_unless((bool) DB::selectOne('SELECT 1 FROM addresses WHERE address_id = ? AND user_id = ?',
            [$id, $this->user()->user_id]), 404, 'Address not found.');
    }

    private function input(Request $request): array
    {
        $d = $request->validate([
            'label' => 'required|string|max:30', 'district' => 'required|string|max:50',
            'address_line' => 'required|string|max:255',
            'latitude' => 'required|numeric|between:-90,90', 'longitude' => 'required|numeric|between:-180,180',
        ]);

        return [$d['label'], $d['district'], $d['address_line'], $d['latitude'], $d['longitude']];
    }
}
