<?php

namespace App\Http\Requests;

use App\Models\Employee;
use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Rule;

/**
 * Validation for create (POST), full update (PUT) and partial update (PATCH). SPEC R-20.
 * Failures return 422 JSON automatically (SPEC R-21).
 * String trimming / empty-to-null is done by Laravel's global middleware.
 */
class EmployeeRequest extends FormRequest
{
    public function authorize(): bool
    {
        return true; // No auth in this exercise (SPEC §2).
    }

    public function rules(): array
    {
        /** @var Employee|null $employee */
        $employee = $this->route('employee');

        // PATCH: validate only the fields that were sent. POST/PUT: every field is required.
        $presence = $this->isMethod('PATCH') ? ['sometimes', 'required'] : ['required'];

        return [
            'name' => [...$presence, 'string', 'max:255'],
            'email' => [
                ...$presence, 'string', 'email', 'max:255',
                Rule::unique('employees', 'email')->ignore($employee?->id),
            ],
            'designation' => [...$presence, 'string', 'max:255'],
            'department' => [...$presence, 'string', 'max:255'],
            // date_format rejects impossible dates such as 2021-02-30.
            'joining_date' => [...$presence, 'date_format:Y-m-d', 'after_or_equal:1950-01-01'],
            'is_active' => [...$presence, 'boolean'],
        ];
    }

    public function messages(): array
    {
        return [
            'joining_date.date_format' => 'The joining date must be a valid date in YYYY-MM-DD format.',
        ];
    }
}
