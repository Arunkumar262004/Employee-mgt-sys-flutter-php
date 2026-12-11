<?php

namespace App\Providers;

use Illuminate\Http\Resources\Json\JsonResource;
use Illuminate\Support\ServiceProvider;

/**
 * Application-wide bootstrapping. This app needs very little: no custom
 * container bindings, just one JSON setting.
 */
class AppServiceProvider extends ServiceProvider
{
    /** Register container bindings (none needed). */
    public function register(): void
    {
        //
    }

    /** Runs after all providers are registered. */
    public function boot(): void
    {
        // API responses wrap their payload in a "data" key, e.g. { "data": {...} }.
        // That is Laravel's default; it is set explicitly because the client relies on it (SPEC §5).
        JsonResource::wrap('data');
    }
}
