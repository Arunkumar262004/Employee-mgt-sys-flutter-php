<?php

namespace App\Models;

use Carbon\CarbonImmutable;
use Carbon\CarbonInterface;
use Database\Factories\EmployeeFactory;
use Illuminate\Database\Eloquent\Builder;
use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;

/**
 * @property int $id
 * @property string $name
 * @property string $email
 * @property string $designation
 * @property string $department
 * @property \Illuminate\Support\Carbon $joining_date
 * @property bool $is_active
 */
class Employee extends Model
{
    /** @use HasFactory<EmployeeFactory> */
    use HasFactory;

    /** Years an employee must have *more than* completed to be highlighted (SPEC R-1). */
    public const LONG_SERVICE_YEARS = 5;

    protected $fillable = [
        'name',
        'email',
        'designation',
        'department',
        'joining_date',
        'is_active',
    ];

    /**
     * Case-insensitive "contains" search over name, email, designation and department (SPEC R-27).
     * LIKE wildcards in the term are escaped, so "%" and "_" match literally. Works on
     * PostgreSQL, MySQL and SQLite: LOWER() on both sides, with an explicit ESCAPE character.
     */
    public function scopeSearch(Builder $query, ?string $term): Builder
    {
        if ($term === null || trim($term) === '') {
            return $query;
        }

        $escaped = str_replace(['!', '%', '_'], ['!!', '!%', '!_'], mb_strtolower(trim($term)));
        $pattern = '%'.$escaped.'%';

        return $query->where(function (Builder $q) use ($pattern) {
            foreach (['name', 'email', 'designation', 'department'] as $column) {
                $q->orWhereRaw("LOWER({$column}) LIKE ? ESCAPE '!'", [$pattern]);
            }
        });
    }

    /** Exact department, case-insensitive (SPEC R-29). */
    public function scopeInDepartment(Builder $query, ?string $department): Builder
    {
        return $department === null
            ? $query
            : $query->whereRaw('LOWER(department) = ?', [mb_strtolower($department)]);
    }

    protected function casts(): array
    {
        return [
            'joining_date' => 'date',
            'is_active' => 'boolean',
        ];
    }

    /**
     * Whole years completed since joining, as of the given day (default: today).
     * A future joining date yields 0 (SPEC §3.2).
     */
    public function yearsOfService(?CarbonInterface $asOf = null): int
    {
        $asOf = self::normaliseDay($asOf);
        $joined = CarbonImmutable::instance($this->joining_date)->startOfDay();

        if ($joined->greaterThan($asOf)) {
            return 0;
        }

        $years = $asOf->year - $joined->year;

        // Not yet reached this year's anniversary -> one fewer completed year.
        // addYearsNoOverflow maps 29 Feb to 28 Feb in non-leap years (SPEC R-3).
        if ($joined->addYearsNoOverflow($years)->greaterThan($asOf)) {
            $years--;
        }

        return $years;
    }

    /**
     * SPEC R-1/R-2: active AND today is strictly after the 5th work anniversary.
     */
    public function isLongServingActive(?CarbonInterface $asOf = null): bool
    {
        if (! $this->is_active) {
            return false;
        }

        $asOf = self::normaliseDay($asOf);
        $anniversary = CarbonImmutable::instance($this->joining_date)
            ->startOfDay()
            ->addYearsNoOverflow(self::LONG_SERVICE_YEARS);

        return $asOf->greaterThan($anniversary);
    }

    private static function normaliseDay(?CarbonInterface $asOf): CarbonImmutable
    {
        return $asOf === null
            ? CarbonImmutable::today()
            : CarbonImmutable::instance($asOf)->startOfDay();
    }
}
