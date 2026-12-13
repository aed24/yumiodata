<?php

namespace App\Http\Controllers;

use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;

class CreatorController extends Controller
{
    public function index()
    {
        $id = $this->user()->user_id;
        $earnings = DB::selectOne('SELECT delivered_sales, earnings FROM v_creator_earnings WHERE creator_id = ?', [$id]);

        return [
            'delivered_sales' => $earnings->delivered_sales ?? 0,
            'earnings' => $earnings->earnings ?? 0,
            'recipes' => DB::select(
                'SELECT r.recipe_id, r.title, r.status, r.servings,
                        (SELECT COUNT(*) FROM recipe_ingredients ri WHERE ri.recipe_id = r.recipe_id) AS ingredient_count,
                        (SELECT ROUND(AVG(score), 1) FROM recipe_ratings rr WHERE rr.recipe_id = r.recipe_id) AS avg_rating
                 FROM recipes r WHERE r.creator_id = ? ORDER BY r.recipe_id DESC', [$id]),
        ];
    }

    public function show(int $id)
    {
        $recipe = $this->owned($id);
        $recipe->ingredients = DB::select(
            'SELECT ri.product_id, p.product_name, p.pack_unit, ri.amount, ri.display_text,
                    ri.substitute_product_id, s.product_name AS substitute_name
             FROM recipe_ingredients ri JOIN products p ON p.product_id = ri.product_id
             LEFT JOIN products s ON s.product_id = ri.substitute_product_id
             WHERE ri.recipe_id = ? ORDER BY ri.sort_order', [$id]);

        return response()->json($recipe);
    }

    public function uploadVideo(Request $request)
    {
        $file = $request->validate(['video' => 'required|file|mimetypes:video/mp4,video/quicktime,video/webm|max:102400'])['video'];

        return response()->json(['video_url' => '/api/videos/'.basename($file->store('videos', 'local'))], 201);
    }

    public function store(Request $request)
    {
        $data = $this->input($request);
        $id = DB::transaction(function () use ($data) {
            DB::insert('INSERT INTO recipes (title, description, video_url, duration_sec, servings, prep_minutes, creator_id) VALUES (?,?,?,?,?,?,?)',
                [...$this->columns($data), $this->user()->user_id]);
            $id = (int) DB::getPdo()->lastInsertId();
            $this->saveIngredients($id, $data['ingredients']);

            return $id;
        });

        return response()->json(['recipe_id' => $id], 201);
    }

    public function update(Request $request, int $id)
    {
        $data = $this->input($request);
        DB::transaction(function () use ($id, $data) {
            $this->editable($id);
            DB::update('UPDATE recipes SET title = ?, description = ?, video_url = ?, duration_sec = ?, servings = ?, prep_minutes = ? WHERE recipe_id = ?',
                [...$this->columns($data), $id]);
            DB::delete('DELETE FROM recipe_ingredients WHERE recipe_id = ?', [$id]);
            $this->saveIngredients($id, $data['ingredients']);
        });

        return ['recipe_id' => $id];
    }

    /** submit: to moderation. unpublish: back to draft, hidden from the feed. */
    public function status(Request $request, int $id)
    {
        $action = $request->validate(['action' => 'required|in:submit,unpublish'])['action'];
        $this->owned($id);
        [$to, $from] = $action === 'submit'
            ? ['PENDING_REVIEW', "'DRAFT','REJECTED'"] : ['DRAFT', "'APPROVED','PENDING_REVIEW'"];
        $changed = DB::update("UPDATE recipes SET status = ? WHERE recipe_id = ? AND status IN ($from)", [$to, $id]);
        abort_unless($changed, 409, 'The recipe is not in a state that allows this.');

        return ['status' => $to];
    }

    public function destroy(int $id)
    {
        DB::transaction(function () use ($id) {
            $this->editable($id);
            DB::delete('DELETE FROM recipes WHERE recipe_id = ?', [$id]);
        });

        return response()->noContent();
    }

    private function owned(int $id, string $lock = ''): object
    {
        $recipe = DB::selectOne(
            "SELECT recipe_id, title, description, video_url, duration_sec, servings, prep_minutes, status
             FROM recipes WHERE recipe_id = ? AND creator_id = ? $lock", [$id, $this->user()->user_id]);
        abort_if(! $recipe, 404, 'Recipe not found.');

        return $recipe;
    }

    private function editable(int $id): void
    {
        abort_unless(in_array($this->owned($id, 'FOR UPDATE')->status, ['DRAFT', 'REJECTED'], true), 409,
            'Unpublish the recipe before changing it.');
    }

    private function input(Request $request): array
    {
        return $request->validate([
            'title' => 'required|string|max:150', 'description' => 'nullable|string|max:5000',
            'video_url' => ['required', 'string', 'max:500', 'regex:#^(/api/videos/[\w.-]+|https://\S+)$#'],
            'duration_sec' => 'required|integer|between:5,180', 'servings' => 'required|integer|between:1,12',
            'prep_minutes' => 'required|integer|between:1,1440',
            'ingredients' => 'present|array|max:40',
            'ingredients.*.product_id' => 'required|integer|distinct',
            'ingredients.*.amount' => 'required|numeric|gt:0|max:999999',
            'ingredients.*.display_text' => 'required|string|max:100',
            'ingredients.*.substitute_product_id' => 'nullable|integer',
        ]);
    }

    private function columns(array $d): array
    {
        return [$d['title'], $d['description'] ?? null, $d['video_url'], $d['duration_sec'], $d['servings'], $d['prep_minutes']];
    }

    private function saveIngredients(int $recipeId, array $ingredients): void
    {
        foreach (array_values($ingredients) as $n => $i) {
            DB::insert('INSERT INTO recipe_ingredients (recipe_id, product_id, amount, display_text, substitute_product_id, sort_order) VALUES (?,?,?,?,?,?)',
                [$recipeId, $i['product_id'], $i['amount'], $i['display_text'], $i['substitute_product_id'] ?? null, $n + 1]);
        }
    }
}
