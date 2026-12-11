<?php

use App\Http\Controllers\Api\EmployeeController;
use Illuminate\Support\Facades\Route;

// Routes here are automatically prefixed with /api (see bootstrap/app.php). SPEC §5.
Route::controller(EmployeeController::class)
    ->prefix('employees')
    ->name('employees.')
    ->group(function () {
        Route::get('/', 'index')->name('index');
        Route::post('/', 'store')->name('store');
        Route::get('/{employee}', 'show')->whereNumber('employee')->name('show');
        Route::match(['put', 'patch'], '/{employee}', 'update')->whereNumber('employee')->name('update');
        Route::delete('/{employee}', 'destroy')->whereNumber('employee')->name('destroy');
    });
