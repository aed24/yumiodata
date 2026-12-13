<?php

use App\Http\Controllers\AddressController;
use App\Http\Controllers\AdminController;
use App\Http\Controllers\AuthController;
use App\Http\Controllers\CartController;
use App\Http\Controllers\CatalogController;
use App\Http\Controllers\CreatorController;
use App\Http\Controllers\OrderController;
use App\Http\Controllers\StaffController;
use Illuminate\Support\Facades\Route;

Route::middleware('throttle:20,1')->group(function () {
    Route::post('auth/register', [AuthController::class, 'register']);
    Route::post('auth/login', [AuthController::class, 'login']);
});
Route::post('payments/webhook', [OrderController::class, 'webhook']);
Route::get('videos/{file}', [CatalogController::class, 'video']);

Route::middleware('auth.jwt')->group(function () {
    Route::get('me', [AuthController::class, 'me']);
    Route::delete('me', [AuthController::class, 'destroy']);

    Route::get('reels', [CatalogController::class, 'reels']);
    Route::get('recipes/{id}', [CatalogController::class, 'recipe']);
    Route::post('recipes/{id}/ratings', [CatalogController::class, 'rate']);
    Route::post('recipes/{id}/add-to-cart', [CartController::class, 'addRecipe']);
    Route::get('products', [CatalogController::class, 'products']);
    Route::get('districts', [CatalogController::class, 'districts']);

    Route::get('cart', [CartController::class, 'show']);
    Route::delete('cart', [CartController::class, 'clear']);
    Route::put('cart/{productId}', [CartController::class, 'setQuantity']);
    Route::delete('cart/{productId}', [CartController::class, 'remove']);

    Route::apiResource('addresses', AddressController::class)->except('show')->parameters(['addresses' => 'id']);

    Route::post('checkout', [OrderController::class, 'checkout']);
    Route::get('orders', [OrderController::class, 'index']);
    Route::get('orders/{id}', [OrderController::class, 'show']);
    Route::patch('orders/{id}/cancel', [OrderController::class, 'cancel']);
    Route::post('orders/{id}/demo-pay', [OrderController::class, 'demoPay']);

    Route::middleware('role:CREATOR')->prefix('creator')->group(function () {
        Route::post('videos', [CreatorController::class, 'uploadVideo']);
        Route::patch('recipes/{id}/status', [CreatorController::class, 'status']);
        Route::apiResource('recipes', CreatorController::class)->parameters(['recipes' => 'id']);
    });

    Route::middleware('role:PICKER,COURIER')->group(function () {
        Route::get('staff/orders', [StaffController::class, 'orders']);
        Route::patch('orders/{id}/status', [StaffController::class, 'advance']);
    });
    Route::middleware('role:PICKER,ADMIN')->group(function () {
        Route::get('stores/{storeId}/inventory', [AdminController::class, 'inventory']);
        Route::put('stores/{storeId}/inventory/{productId}', [AdminController::class, 'setStock']);
    });

    Route::middleware('role:ADMIN')->prefix('admin')->group(function () {
        Route::get('overview', [AdminController::class, 'overview']);
        Route::get('orders', [AdminController::class, 'orders']);
        Route::get('recipes', [AdminController::class, 'recipes']);
        Route::patch('recipes/{id}', [AdminController::class, 'moderate']);
        Route::get('products', [AdminController::class, 'products']);
        Route::post('products', [AdminController::class, 'saveProduct']);
        Route::put('products/{id}', [AdminController::class, 'saveProduct']);
        Route::get('stores', [AdminController::class, 'stores']);
        Route::post('stores', [AdminController::class, 'saveStore']);
        Route::put('stores/{id}', [AdminController::class, 'saveStore']);
        Route::get('users', [AdminController::class, 'users']);
        Route::post('users', [AdminController::class, 'createUser']);
        Route::patch('users/{id}', [AdminController::class, 'updateUser']);
        Route::delete('{type}/{id}', [AdminController::class, 'destroy'])->whereIn('type', ['products', 'stores', 'users']);
        Route::get('invoices', [AdminController::class, 'invoices']);
        Route::get('audit', [AdminController::class, 'audit']);
    });
});
