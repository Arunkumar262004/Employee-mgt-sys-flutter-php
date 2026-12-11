<?php

namespace Database\Seeders;

use App\Models\Employee;
use Carbon\CarbonImmutable;
use Illuminate\Database\Seeder;

class DatabaseSeeder extends Seeder
{
    /**
     * Deterministic demo data. Joining dates are relative to *today* so the demo
     * always shows every branch of the highlight rule (SPEC §4).
     *
     * Seeds only an empty table, so re-running never brings back deleted rows or
     * overwrites edits made through the app (SPEC §8).
     */
    public function run(): void
    {
        if (Employee::query()->exists()) {
            $this->command?->info('Employees table already has data; skipping demo seed.');

            return;
        }

        $today = CarbonImmutable::today();

        // [name, designation, department, joining date, active]
        $rows = [
            // Active and more than 5 years -> highlighted
            ['Aarav Sharma',    'Engineering Manager', 'Engineering', $today->subYears(9)->subMonths(8), true],
            ['Priya Nair',      'Senior Engineer',     'Engineering', $today->subYears(7)->subMonths(2), true],
            ['Rohan Mehta',     'Finance Lead',        'Finance',     $today->subYears(11),              true],
            ['Sneha Iyer',      'HR Business Partner', 'HR',          $today->subYears(6)->subDays(40),  true],
            ['Vikram Rao',      'Sales Director',      'Sales',       $today->subYears(8)->subMonths(5), true],
            // Boundary: 5 years + 1 day -> highlighted (SPEC R-2)
            ['Kavya Reddy',     'QA Lead',             'Engineering', $today->subYears(5)->subDay(),     true],
            // Boundary: exactly 5 years today -> NOT highlighted (SPEC R-2)
            ['Arjun Kapoor',    'Product Manager',     'Product',     $today->subYears(5),               true],
            // Active but less than 5 years -> not highlighted
            ['Meera Pillai',    'Software Engineer',   'Engineering', $today->subYears(3)->subMonths(4), true],
            ['Karan Malhotra',  'UX Designer',         'Product',     $today->subYears(1)->subMonths(7), true],
            ['Ananya Gupta',    'Account Executive',   'Sales',       $today->subMonths(5),              true],
            ['Ishaan Verma',    'Data Analyst',        'Finance',     $today->subYears(4)->subMonths(11), true],
            // Inactive veterans -> not highlighted (SPEC R-1)
            ['Divya Menon',     'Senior Engineer',     'Engineering', $today->subYears(10)->subMonths(3), false],
            ['Rahul Desai',     'Recruiter',           'HR',          $today->subYears(6)->subMonths(6), false],
            // Inactive and new -> not highlighted
            ['Neha Joshi',      'Sales Associate',     'Sales',       $today->subYears(2),               false],
            ['Siddharth Bose',  'Intern',              'Engineering', $today->subMonths(2),              false],
        ];

        foreach ($rows as [$name, $designation, $department, $joined, $active]) {
            Employee::query()->create([
                'name' => $name,
                'email' => self::emailFor($name),
                'designation' => $designation,
                'department' => $department,
                'joining_date' => $joined->toDateString(),
                'is_active' => $active,
            ]);
        }
    }

    private static function emailFor(string $name): string
    {
        return strtolower(str_replace(' ', '.', $name)).'@zylu.example';
    }
}
