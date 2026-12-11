<?php

namespace Tests\Feature;

use App\Models\Employee;
use Carbon\CarbonImmutable;
use Database\Seeders\DatabaseSeeder;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

/** SPEC §5.3 to §5.6: create, update, delete and validation (R-17 to R-21). */
class EmployeeCrudTest extends TestCase
{
    use RefreshDatabase;

    protected function setUp(): void
    {
        parent::setUp();
        $this->travelTo(CarbonImmutable::parse('2026-12-10 09:00:00'));
    }

    /** @return array<string, mixed> */
    private function payload(array $overrides = []): array
    {
        return array_merge([
            'name' => 'Riya Sen',
            'email' => 'riya.sen@zylu.example',
            'designation' => 'QA Engineer',
            'department' => 'Engineering',
            'joining_date' => '2020-01-15',
            'is_active' => true,
        ], $overrides);
    }

    // ---- Create (R-17) ---------------------------------------------------------

    public function test_store_creates_employee_and_returns_201_with_derived_fields(): void
    {
        $this->postJson('/api/employees', $this->payload())
            ->assertCreated()
            ->assertJsonPath('data.name', 'Riya Sen')
            ->assertJsonPath('data.joining_date', '2020-01-15')
            ->assertJsonPath('data.is_active', true)
            ->assertJsonPath('data.years_of_service', 6)
            ->assertJsonPath('data.is_long_serving_active', true);

        $this->assertDatabaseHas('employees', ['email' => 'riya.sen@zylu.example', 'is_active' => true]);
        $this->assertDatabaseCount('employees', 1);
    }

    public function test_store_trims_input(): void
    {
        $this->postJson('/api/employees', $this->payload(['name' => '  Riya Sen  ']))
            ->assertCreated()
            ->assertJsonPath('data.name', 'Riya Sen');
    }

    // ---- Validation (R-20, R-21) -------------------------------------------------

    public function test_store_requires_all_fields(): void
    {
        $this->postJson('/api/employees', [])
            ->assertUnprocessable()
            ->assertJsonValidationErrors([
                'name', 'email', 'designation', 'department', 'joining_date', 'is_active',
            ]);
    }

    public function test_store_rejects_invalid_values(): void
    {
        $this->postJson('/api/employees', $this->payload([
            'name' => '   ',
            'email' => 'not-an-email',
            'joining_date' => '2021-02-30',
            'is_active' => 'maybe',
        ]))
            ->assertUnprocessable()
            ->assertJsonValidationErrors(['name', 'email', 'joining_date', 'is_active'])
            ->assertJsonMissingValidationErrors(['designation', 'department']);
    }

    public function test_store_rejects_joining_date_before_1950(): void
    {
        $this->postJson('/api/employees', $this->payload(['joining_date' => '1949-12-31']))
            ->assertUnprocessable()
            ->assertJsonValidationErrors(['joining_date']);
    }

    public function test_store_rejects_duplicate_email(): void
    {
        Employee::factory()->create(['email' => 'riya.sen@zylu.example']);

        $this->postJson('/api/employees', $this->payload())
            ->assertUnprocessable()
            ->assertJsonValidationErrors(['email']);
    }

    // ---- Update (R-18) -----------------------------------------------------------

    public function test_put_replaces_fields_and_recalculates_highlight(): void
    {
        $employee = Employee::factory()->joinedOn('2018-03-01')->create();

        $this->putJson("/api/employees/{$employee->id}", $this->payload(['is_active' => false]))
            ->assertOk()
            ->assertJsonPath('data.id', $employee->id)
            ->assertJsonPath('data.name', 'Riya Sen')
            ->assertJsonPath('data.is_active', false)
            ->assertJsonPath('data.is_long_serving_active', false);

        $this->assertDatabaseHas('employees', [
            'id' => $employee->id,
            'email' => 'riya.sen@zylu.example',
            'is_active' => false,
        ]);
    }

    public function test_put_requires_all_fields(): void
    {
        $employee = Employee::factory()->create();

        $this->putJson("/api/employees/{$employee->id}", ['name' => 'Only Name'])
            ->assertUnprocessable()
            ->assertJsonValidationErrors(['email', 'designation', 'department', 'joining_date', 'is_active']);
    }

    public function test_patch_updates_only_given_fields(): void
    {
        $employee = Employee::factory()->joinedOn('2023-06-15')->create(['name' => 'Old Name']);

        $this->patchJson("/api/employees/{$employee->id}", ['joining_date' => '2019-06-15'])
            ->assertOk()
            ->assertJsonPath('data.name', 'Old Name')
            ->assertJsonPath('data.years_of_service', 7)
            ->assertJsonPath('data.is_long_serving_active', true);
    }

    public function test_update_allows_keeping_own_email_but_not_anothers(): void
    {
        $employee = Employee::factory()->create(['email' => 'me@zylu.example']);
        Employee::factory()->create(['email' => 'taken@zylu.example']);

        $this->putJson("/api/employees/{$employee->id}", $this->payload(['email' => 'me@zylu.example']))
            ->assertOk();

        $this->patchJson("/api/employees/{$employee->id}", ['email' => 'taken@zylu.example'])
            ->assertUnprocessable()
            ->assertJsonValidationErrors(['email']);
    }

    public function test_update_unknown_employee_returns_404(): void
    {
        $this->putJson('/api/employees/999', $this->payload())->assertNotFound();
    }

    // ---- Delete (R-19) -----------------------------------------------------------

    public function test_destroy_deletes_employee_and_returns_204(): void
    {
        $employee = Employee::factory()->create();

        $this->deleteJson("/api/employees/{$employee->id}")->assertNoContent();

        $this->assertDatabaseMissing('employees', ['id' => $employee->id]);
        $this->getJson("/api/employees/{$employee->id}")->assertNotFound();
    }

    public function test_destroy_unknown_employee_returns_404(): void
    {
        $this->deleteJson('/api/employees/999')->assertNotFound()->assertJsonStructure(['message']);
    }

    // ---- Seeder safety (SPEC §8) -------------------------------------------------

    public function test_seeder_does_not_touch_a_table_that_has_data(): void
    {
        Employee::factory()->create(['name' => 'Kept By User']);

        $this->seed(DatabaseSeeder::class);

        $this->assertDatabaseCount('employees', 1);
        $this->assertDatabaseHas('employees', ['name' => 'Kept By User']);
    }
}
