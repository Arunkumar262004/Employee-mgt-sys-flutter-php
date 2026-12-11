<?php

namespace Tests\Unit;

use App\Models\Employee;
use Carbon\CarbonImmutable;
use PHPUnit\Framework\Attributes\DataProvider;
use Tests\TestCase;

/**
 * SPEC §4: highlight rule R-1, boundary R-2, leap day R-3; years_of_service from §3.2.
 * Pure model logic, with no database involved.
 */
class EmployeeLongServiceRuleTest extends TestCase
{
    private const AS_OF = '2026-12-10';

    private function employee(string $joined, bool $active = true): Employee
    {
        return new Employee(['joining_date' => $joined, 'is_active' => $active]);
    }

    /** @return array<string, array{string, bool, int, bool}> */
    public static function specExamples(): array
    {
        // [joining_date, active, expected years, expected highlighted] (the SPEC §4 table)
        return [
            'active, well over 5 years' => ['2018-03-01', true, 8, true],
            'active, 5 years + 1 day' => ['2021-12-09', true, 5, true],
            'active, exactly 5 years' => ['2021-12-10', true, 5, false],
            'active, 5 years - 1 day' => ['2021-12-11', true, 4, false],
            'active, under 5 years' => ['2023-06-15', true, 3, false],
            'inactive veteran' => ['2015-01-20', false, 11, false],
            'joined today' => ['2026-12-10', true, 0, false],
            'future joining date' => ['2027-01-15', true, 0, false],
        ];
    }

    #[DataProvider('specExamples')]
    public function test_spec_examples(string $joined, bool $active, int $years, bool $highlighted): void
    {
        $asOf = CarbonImmutable::parse(self::AS_OF);
        $employee = $this->employee($joined, $active);

        $this->assertSame($years, $employee->yearsOfService($asOf));
        $this->assertSame($highlighted, $employee->isLongServingActive($asOf));
    }

    public function test_leap_day_joiner_anniversary_falls_on_28_february(): void
    {
        $employee = $this->employee('2020-02-29');

        // 5th anniversary in non-leap 2025 is 28 Feb (SPEC R-3).
        $this->assertSame(4, $employee->yearsOfService(CarbonImmutable::parse('2025-02-27')));
        $this->assertSame(5, $employee->yearsOfService(CarbonImmutable::parse('2025-02-28')));
        $this->assertFalse($employee->isLongServingActive(CarbonImmutable::parse('2025-02-28')));
        $this->assertTrue($employee->isLongServingActive(CarbonImmutable::parse('2025-03-01')));
    }

    public function test_time_of_day_is_ignored(): void
    {
        $employee = $this->employee('2021-12-10');

        // Late on the anniversary day is still "exactly 5 years".
        $this->assertFalse($employee->isLongServingActive(CarbonImmutable::parse('2026-12-10 23:59:59')));
    }

    public function test_defaults_to_today(): void
    {
        $this->travelTo(CarbonImmutable::parse(self::AS_OF.' 10:00:00'));

        $this->assertTrue($this->employee('2021-12-09')->isLongServingActive());
        $this->assertFalse($this->employee('2021-12-10')->isLongServingActive());
    }
}
