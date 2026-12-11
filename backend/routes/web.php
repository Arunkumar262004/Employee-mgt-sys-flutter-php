<?php

use Illuminate\Support\Facades\Route;

// The app has no web pages. The root URL just describes the API, so opening
// http://127.0.0.1:8000/ in a browser shows something useful.
Route::get('/', fn () => response()->json([
    'app' => config('app.name'),
    'endpoints' => [
        'GET    /api/employees?search=&status=&department=&highlighted=',
        'GET    /api/employees/{id}',
        'POST   /api/employees',
        'PUT    /api/employees/{id}',
        'PATCH  /api/employees/{id}',
        'DELETE /api/employees/{id}',
    ],
]));
