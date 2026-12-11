<?php

namespace Tests\Feature;

use App\Models\Employee;
use Carbon\CarbonImmutable;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

/** SPEC §5.1 query parameters: search and filters (R-27 to R-31). */
class EmployeeFilterTest extends TestCase
{
    use RefreshDatabase;

    protected function setUp(): void
    {
        parent::setUp();
        $this->travelTo(CarbonImmutable::parse('2026-12-10 09:00:00'));

        // Highlighted: Asha, Farhan. Not: Bilal (< 5 yrs), Chitra (inactive), Dev (inactive, new), Esha.
        $rows = [
            ['Asha Rao',     'asha@zylu.example',   'Senior Engineer',  'Engineering', '2017-01-01', true],
            ['Bilal Khan',   'bilal@zylu.example',  'Engineer',         'Engineering', '2024-01-01', true],
            ['Chitra Das',   'chitra@zylu.example', 'Accountant',       'Finance',     '2015-01-01', false],
            ['Dev Patel',    'dev@zylu.example',    'Sales Associate',  'Sales',       '2025-01-01', false],
            ['Esha 100%_x',  'esha@zylu.example',   'Recruiter',        'HR',          '2023-01-01', true],
            ['Farhan Ali',   'farhan@sales.example', 'Account Manager', 'Sales',       '2018-05-05', true],
        ];
        foreach ($rows as [$name, $email, $designation, $department, $joined, $active]) {
            Employee::factory()->create(compact('name', 'email', 'designation', 'department') + [
                'joining_date' => $joined,
                'is_active' => $active,
            ]);
        }
    }

    /** @return list<string> */
    private function names(string $query): array
    {
        return $this->getJson('/api/employees'.$query)->assertOk()->json('data.*.name');
    }

    // ---- search (R-27) -----------------------------------------------------------

    public function test_search_matches_name_case_insensitively(): void
    {
        $this->assertSame(['Asha Rao'], $this->names('?search=ASHA'));
    }

    public function test_search_matches_email_designation_and_department(): void
    {
        $this->assertSame(['Farhan Ali'], $this->names('?search=sales.example'));          // email
        $this->assertSame(['Chitra Das'], $this->names('?search=accountant'));             // designation
        $this->assertSame(['Dev Patel', 'Farhan Ali'], $this->names('?search=sales'));     // department / email
        $this->assertSame(['Asha Rao', 'Bilal Khan'], $this->names('?search=engineer'));   // designation + dept
    }

    public function test_search_treats_like_wildcards_literally(): void
    {
        $this->assertSame(['Esha 100%_x'], $this->names('?search='.rawurlencode('%_')));
        $this->assertSame([], $this->names('?search='.rawurlencode('a_h')));
    }

    public function test_blank_search_returns_everyone(): void
    {
        $this->assertCount(6, $this->names('?search=%20%20'));
    }

    // ---- status / department / highlighted (R-28 to R-30) --------------------------

    public function test_status_filter(): void
    {
        $this->assertSame(['Chitra Das', 'Dev Patel'], $this->names('?status=inactive'));
        $this->assertCount(4, $this->names('?status=active'));
        $this->assertCount(6, $this->names('?status=all'));
    }

    public function test_department_filter_is_exact_and_case_insensitive(): void
    {
        $this->assertSame(['Dev Patel', 'Farhan Ali'], $this->names('?department=sales'));
        $this->assertSame([], $this->names('?department=Sale'));
    }

    public function test_highlighted_filter_uses_the_same_rule_as_the_flag(): void
    {
        $response = $this->getJson('/api/employees?highlighted=1')->assertOk();

        $this->assertSame(['Asha Rao', 'Farhan Ali'], $response->json('data.*.name'));
        $this->assertSame([true, true], $response->json('data.*.is_long_serving_active'));
        $this->assertCount(6, $this->names('?highlighted=0'));
    }

    public function test_filters_combine_with_and_and_meta_reflects_them(): void
    {
        $this->getJson('/api/employees?search=a&department=Sales&status=active&highlighted=1')
            ->assertOk()
            ->assertJsonPath('data.*.name', ['Farhan Ali'])
            ->assertJsonPath('meta.total', 6)
            ->assertJsonPath('meta.matched', 1)
            ->assertJsonPath('meta.long_serving_active', 1)
            ->assertJsonPath('meta.departments', ['Engineering', 'Finance', 'HR', 'Sales']);
    }

    public function test_no_match_returns_empty_data_with_full_total(): void
    {
        $this->getJson('/api/employees?search=nobody')
            ->assertOk()
            ->assertJsonPath('data', [])
            ->assertJsonPath('meta.total', 6)
            ->assertJsonPath('meta.matched', 0);
    }

    // ---- validation (R-31) -------------------------------------------------------

    public function test_invalid_filter_values_return_422(): void
    {
        $this->getJson('/api/employees?status=retired')
            ->assertUnprocessable()
            ->assertJsonValidationErrors(['status']);

        $this->getJson('/api/employees?highlighted=maybe')
            ->assertUnprocessable()
            ->assertJsonValidationErrors(['highlighted']);

        $this->getJson('/api/employees?search='.str_repeat('x', 101))
            ->assertUnprocessable()
            ->assertJsonValidationErrors(['search']);
    }
}
