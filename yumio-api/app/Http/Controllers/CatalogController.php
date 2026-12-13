<?php

namespace App\Http\Controllers;

use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;

class CatalogController extends Controller
{
    private const PER_PAGE = 10;

    public function reels(Request $request)
    {
        $page = max(1, $request->integer('page', 1));
        $rows = DB::select(
            'SELECT * FROM v_reels_feed ORDER BY created_at DESC, recipe_id DESC LIMIT ? OFFSET ?',
            [self::PER_PAGE + 1, ($page - 1) * self::PER_PAGE]
        );
        $more = count($rows) > self::PER_PAGE;
        $rows = array_slice($rows, 0, self::PER_PAGE);
        $ingredients = $this->ingredients(array_column($rows, 'recipe_id'), $request);
        foreach ($rows as $row) {
            unset($row->created_at);
            $row->ingredients = $ingredients[$row->recipe_id] ?? [];
        }

        return ['data' => $rows, 'next_page' => $more ? $page + 1 : null];
    }

    public function recipe(Request $request, int $id)
    {
        $recipe = DB::selectOne(
            'SELECT f.recipe_id, f.title, f.creator, f.video_url, f.servings, f.prep_minutes,
                    f.avg_rating, f.rating_count, r.description
             FROM v_reels_feed f JOIN recipes r ON r.recipe_id = f.recipe_id WHERE f.recipe_id = ?', [$id]);
        abort_if(! $recipe, 404, 'Recipe not found.');
        $recipe->ingredients = $this->ingredients([$id], $request)[$id] ?? [];
        $recipe->ratings = DB::select(
            'SELECT u.full_name, rr.score, rr.comment, '.self::iso('rr.created_at', 'created_at').'
             FROM recipe_ratings rr JOIN users u ON u.user_id = rr.customer_id
             WHERE rr.recipe_id = ? ORDER BY rr.rating_id DESC LIMIT 20', [$id]);
        $recipe->can_rate = (bool) DB::selectOne( // BR-12
            "SELECT EXISTS (SELECT 1 FROM order_items oi JOIN orders o ON o.order_id = oi.order_id
                            WHERE o.customer_id = ? AND o.status = 'DELIVERED' AND oi.source_recipe_id = ?)
                AND NOT EXISTS (SELECT 1 FROM recipe_ratings WHERE customer_id = ? AND recipe_id = ?) AS ok",
            [$this->user()->user_id, $id, $this->user()->user_id, $id])->ok;

        return response()->json($recipe);
    }

    public function rate(Request $request, int $id)
    {
        $data = $request->validate(['score' => 'required|integer|between:1,5', 'comment' => 'nullable|string|max:500']);
        DB::insert('INSERT INTO recipe_ratings (recipe_id, customer_id, score, comment) VALUES (?,?,?,?)',
            [$id, $this->user()->user_id, $data['score'], $data['comment'] ?? null]);

        return response()->json(['message' => 'Rating saved.'], 201);
    }

    public function products(Request $request)
    {
        $store = $this->servingStore($request->integer('address_id') ?: null);
        $sql = 'SELECT p.product_id, p.product_name, p.category, p.pack_size, p.pack_unit, p.price,
                       COALESCE(i.stock_qty, 0) AS stock_qty
                FROM products p LEFT JOIN inventory i ON i.product_id = p.product_id AND i.store_id = ?
                WHERE p.is_active';
        $args = [$store?->store_id];
        if ($q = trim((string) $request->query('q'))) {
            $sql .= ' AND p.product_name LIKE ?';
            $args[] = '%'.addcslashes($q, '%_\\').'%';
        }
        if ($category = $request->query('category')) {
            $sql .= ' AND p.category = ?';
            $args[] = $category;
        }

        return ['store' => $store, 'data' => DB::select($sql.' ORDER BY p.category, p.product_name LIMIT 200', $args)];
    }

    public function districts()
    {
        return array_column(DB::select('SELECT district FROM stores WHERE is_active ORDER BY district'), 'district');
    }

    public function video(string $file)
    {
        $path = storage_path('app/private/videos/'.basename($file));
        abort_unless(is_file($path), 404);

        return response()->file($path); // supports Range requests, which iOS needs
    }

    /** Ingredients per recipe, with the availability the BR-04 one-tap add would find right now. */
    private function ingredients(array $recipeIds, Request $request): array
    {
        if (! $recipeIds) {
            return [];
        }
        $store = $this->servingStore($request->integer('address_id') ?: null)?->store_id;
        $rows = DB::select(
            "SELECT ri.recipe_id, ri.display_text, ri.amount, p.product_id, p.product_name, p.pack_size, p.pack_unit, p.price,
                    s.product_name AS substitute_name, s.pack_size AS substitute_pack_size, s.price AS substitute_price,
                    CASE WHEN p.is_active AND ip.stock_qty > 0 THEN 'ADDED'
                         WHEN s.is_active AND s.pack_unit = p.pack_unit AND ins.stock_qty > 0 THEN 'SUBSTITUTED'
                         ELSE 'SKIPPED' END AS availability
             FROM recipe_ingredients ri
             JOIN products p ON p.product_id = ri.product_id
             LEFT JOIN products s ON s.product_id = ri.substitute_product_id
             LEFT JOIN inventory ip  ON ip.store_id = ?  AND ip.product_id = p.product_id
             LEFT JOIN inventory ins ON ins.store_id = ? AND ins.product_id = s.product_id
             WHERE ri.recipe_id IN (".self::marks($recipeIds).') ORDER BY ri.recipe_id, ri.sort_order',
            [$store, $store, ...$recipeIds]
        );
        $grouped = [];
        foreach ($rows as $row) {
            $row->availability = $store ? $row->availability : null;
            $grouped[$row->recipe_id][] = $row;
        }

        return $grouped;
    }
}
