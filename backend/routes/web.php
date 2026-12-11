<?php

use Illuminate\Support\Facades\Route;

Route::get('/', fn () => response()->json([
    'app' => config('app.name'),
    'endpoints' => [
        'GET /api/employees',
        'GET /api/employees/{id}',
    ],
]));
