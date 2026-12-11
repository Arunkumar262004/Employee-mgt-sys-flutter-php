<?php

/*
|--------------------------------------------------------------------------
| Application bootstrap (Laravel 11+ style)
|--------------------------------------------------------------------------
| Creates the application and wires routing, middleware and exception
| handling. Used by both public/index.php (HTTP) and artisan (CLI).
*/

use Illuminate\Foundation\Application;
use Illuminate\Foundation\Configuration\Exceptions;
use Illuminate\Foundation\Configuration\Middleware;
use Illuminate\Http\Request;

return Application::configure(basePath: dirname(__DIR__))
    ->withRouting(
        web: __DIR__.'/../routes/web.php',
        // Everything in routes/api.php is served under the /api prefix with the
        // stateless "api" middleware group (no sessions, no CSRF).
        api: __DIR__.'/../routes/api.php',
        commands: __DIR__.'/../routes/console.php',
        // GET /up returns 200 when the app boots; handy as a health check.
        health: '/up',
    )
    ->withMiddleware(function (Middleware $middleware): void {
        // Laravel's defaults are enough. They include CORS for api/* (so the
        // Flutter web build can call the API), string trimming, and turning
        // empty strings into null.
    })
    ->withExceptions(function (Exceptions $exceptions): void {
        // Always answer API routes with JSON, never an HTML error page.
        // Examples: 404 for an unknown employee (SPEC R-9), 422 validation errors (SPEC R-21).
        $exceptions->shouldRenderJsonWhen(
            fn (Request $request) => $request->is('api/*') || $request->expectsJson()
        );
    })->create();
