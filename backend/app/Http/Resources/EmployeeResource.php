<?php

namespace App\Http\Resources;

use App\Models\Employee;
use Carbon\CarbonImmutable;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

/**
 * Serialises an employee into the shape defined in SPEC §5.1.
 *
 * @mixin Employee
 */
class EmployeeResource extends JsonResource
{
    public function toArray(Request $request): array
    {
        $asOf = CarbonImmutable::today();

        return [
            'id' => $this->id,
            'name' => $this->name,
            'email' => $this->email,
            'designation' => $this->designation,
            'department' => $this->department,
            'joining_date' => $this->joining_date->toDateString(),
            'is_active' => $this->is_active,
            'years_of_service' => $this->yearsOfService($asOf),
            'is_long_serving_active' => $this->isLongServingActive($asOf),
        ];
    }
}
