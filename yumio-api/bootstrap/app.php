<?php

use App\Http\Middleware\Authenticate;
use App\Http\Middleware\RequireRole;
use App\Support\DbError;
use Illuminate\Database\QueryException;
use Illuminate\Foundation\Application;
use Illuminate\Foundation\Configuration\Exceptions;
use Illuminate\Foundation\Configuration\Middleware;
use Illuminate\Http\Request;

return Application::configure(basePath: dirname(__DIR__))
    ->withRouting(
        web: __DIR__.'/../routes/web.php',
        api: __DIR__.'/../routes/api.php',
        health: '/up',
    )
    ->withMiddleware(function (Middleware $middleware): void {
        $middleware->alias(['auth.jwt' => Authenticate::class, 'role' => RequireRole::class]);
    })
    ->withExceptions(function (Exceptions $exceptions): void {
        $exceptions->shouldRenderJsonWhen(fn (Request $request) => $request->is('api/*'));
        // Business rules live in the database; turn their errors into readable answers.
        $exceptions->render(fn (QueryException $e) => DbError::toResponse($e));
        $exceptions->dontReportWhen(fn (Throwable $e) => $e instanceof QueryException && DbError::toResponse($e) !== null);
    })->create();
