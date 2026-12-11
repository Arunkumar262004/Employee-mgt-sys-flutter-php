<?php

namespace Tests;

use Illuminate\Foundation\Testing\TestCase as BaseTestCase;
use RuntimeException;

abstract class TestCase extends BaseTestCase
{
    /**
     * Runs right after the app boots and BEFORE traits such as RefreshDatabase.
     */
    protected function refreshApplication(): void
    {
        parent::refreshApplication();
        $this->assertUsingInMemoryDatabase();
    }

    /**
     * Safety net: feature tests wipe the database (RefreshDatabase). Refuse to run
     * unless the default connection is in-memory SQLite with no DB_URL override,
     * so a misconfigured .env can never destroy real (e.g. cloud) data.
     * Checks config only, without opening any connection.
     */
    private function assertUsingInMemoryDatabase(): void
    {
        $config = $this->app['config'];
        $default = $config->get('database.default');
        $connection = $config->get("database.connections.{$default}", []);

        $safe = $default === 'sqlite'
            && ($connection['database'] ?? null) === ':memory:'
            && empty($connection['url']);

        if (! $safe) {
            throw new RuntimeException(sprintf(
                'Refusing to run tests: default connection "%s" is not in-memory SQLite (database: %s, url set: %s). See phpunit.xml.',
                $default,
                $connection['database'] ?? 'n/a',
                empty($connection['url']) ? 'no' : 'yes',
            ));
        }
    }
}
