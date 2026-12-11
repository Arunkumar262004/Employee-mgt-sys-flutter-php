<?php

namespace App\Http\Resources;

use App\Models\Employee;
use Carbon\CarbonImmutable;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

/**
 * Serialises an employee into the JSON shape defined in SPEC §5.1.
 *
 * Besides the stored columns, it adds two *derived* fields that depend on
 * today's date and are therefore computed per request, never stored:
 * `years_of_service` and `is_long_serving_active` (the green highlight).
 *
 * @mixin Employee
 */
class EmployeeResource extends JsonResource
{
    /**
     * @return array<string, mixed>
     */
    public function toArray(Request $request): array
    {
        // Evaluate both derived fields against the same "today", so they can
        // never disagree, even if a request runs across midnight.
        $asOf = CarbonImmutable::today();

        return [
            'id' => $this->id,
            'name' => $this->name,
            'email' => $this->email,
            'designation' => $this->designation,
            'department' => $this->department,
            'joining_date' => $this->joining_date->toDateString(), // "YYYY-MM-DD"
            'is_active' => $this->is_active,
            'years_of_service' => $this->yearsOfService($asOf),
            'is_long_serving_active' => $this->isLongServingActive($asOf),
        ];
    }
}
