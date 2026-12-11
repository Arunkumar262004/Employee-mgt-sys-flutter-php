<?php

namespace Tests\Feature;

use App\Models\Employee;
use Carbon\CarbonImmutable;
use Database\Seeders\DatabaseSeeder;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

/** SPEC §5: API contract (R-5 to R-9). */
class EmployeeApiTest extends TestCase
{
    use RefreshDatabase;

    protected function setUp(): void
    {
        parent::setUp();
        $this->travelTo(CarbonImmutable::parse('2026-12-10 09:00:00'));
    }

    public function test_index_returns_all_employees_sorted_by_name_with_derived_fields(): void
    {
        Employee::factory()->joinedOn('2018-03-01')->create(['name' => 'Zara Veteran']);
        Employee::factory()->joinedOn('2021-12-10')->create(['name' => 'Bala Exactly Five']);
        Employee::factory()->inactive()->joinedOn('2015-01-20')->create(['name' => 'Mira Inactive']);

        $response = $this->getJson('/api/employees');

        $response->assertOk()
            ->assertJsonCount(3, 'data')
            ->assertJsonStructure([
                'data' => [[
                    'id', 'name', 'email', 'designation', 'department',
                    'joining_date', 'is_active', 'years_of_service', 'is_long_serving_active',
                ]],
                'meta' => ['total', 'long_serving_active', 'long_service_threshold_years', 'as_of'],
            ])
            ->assertJsonPath('data.*.name', ['Bala Exactly Five', 'Mira Inactive', 'Zara Veteran'])
            ->assertJsonPath('data.*.is_long_serving_active', [false, false, true])
            ->assertJsonPath('data.*.years_of_service', [5, 11, 8])
            ->assertJsonPath('data.2.joining_date', '2018-03-01')
            ->assertJsonPath('data.2.is_active', true)
            ->assertJsonPath('meta.total', 3)
            ->assertJsonPath('meta.matched', 3)
            ->assertJsonPath('meta.long_serving_active', 1)
            ->assertJsonPath('meta.long_service_threshold_years', 5)
            ->assertJsonPath('meta.as_of', '2026-12-10');
    }

    public function test_meta_lists_distinct_departments_sorted(): void
    {
        Employee::factory()->create(['department' => 'Sales']);
        Employee::factory()->create(['department' => 'Engineering']);
        Employee::factory()->create(['department' => 'Sales']);

        $this->getJson('/api/employees')
            ->assertOk()
            ->assertJsonPath('meta.departments', ['Engineering', 'Sales']);
    }

    public function test_index_with_no_employees_returns_empty_list(): void
    {
        $this->getJson('/api/employees')
            ->assertOk()
            ->assertExactJson([
                'data' => [],
                'meta' => [
                    'total' => 0,
                    'matched' => 0,
                    'long_serving_active' => 0,
                    'departments' => [],
                    'long_service_threshold_years' => 5,
                    'as_of' => '2026-12-10',
                ],
            ]);
    }

    public function test_show_returns_single_employee(): void
    {
        $employee = Employee::factory()->joinedOn('2021-12-09')->create();

        $this->getJson("/api/employees/{$employee->id}")
            ->assertOk()
            ->assertJsonPath('data.id', $employee->id)
            ->assertJsonPath('data.email', $employee->email)
            ->assertJsonPath('data.is_long_serving_active', true);
    }

    public function test_show_unknown_employee_returns_json_404(): void
    {
        $this->getJson('/api/employees/999')
            ->assertNotFound()
            ->assertJsonStructure(['message']);
    }

    public function test_seeder_covers_every_branch_of_the_rule(): void
    {
        $this->seed(DatabaseSeeder::class);

        $meta = $this->getJson('/api/employees')->assertOk()->json('meta');

        $this->assertSame(15, $meta['total']);
        $this->assertSame(6, $meta['long_serving_active']);
    }

    public function test_cors_allows_browser_clients(): void
    {
        $this->getJson('/api/employees', ['Origin' => 'http://localhost:5000'])
            ->assertOk()
            ->assertHeader('Access-Control-Allow-Origin', '*');
    }
}
