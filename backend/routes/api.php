<?php

use App\Http\Controllers\Api\EmployeeController;
use Illuminate\Support\Facades\Route;

/*
|--------------------------------------------------------------------------
| API routes (SPEC §5)
|--------------------------------------------------------------------------
| Everything here is automatically prefixed with /api (see bootstrap/app.php).
|
|   GET            /api/employees          index    list, with optional search/filters
|   POST           /api/employees          store    create         -> 201
|   GET            /api/employees/{id}     show     one employee   -> 404 if unknown
|   PUT | PATCH    /api/employees/{id}     update   full / partial update
|   DELETE         /api/employees/{id}     destroy  delete         -> 204
|
| {employee} uses route-model binding: Laravel loads the Employee by id and
| returns a JSON 404 automatically when it does not exist. whereNumber()
| makes non-numeric ids (e.g. /employees/abc) a plain 404 as well.
*/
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
