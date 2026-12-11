<?php

namespace App\Http\Requests;

use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Rule;

/**
 * Query parameters for GET /api/employees: search and filters (SPEC R-27 to R-31).
 * Laravel's global middleware trims strings and turns blank values into null.
 */
class EmployeeIndexRequest extends FormRequest
{
    public function authorize(): bool
    {
        return true;
    }

    public function rules(): array
    {
        return [
            'search' => ['nullable', 'string', 'max:100'],
            'status' => ['nullable', Rule::in(['all', 'active', 'inactive'])],
            'department' => ['nullable', 'string', 'max:255'],
            'highlighted' => ['nullable', 'boolean'],
        ];
    }

    public function search(): ?string
    {
        return $this->validated('search');
    }

    /** true = active only, false = inactive only, null = no filter. */
    public function activeFilter(): ?bool
    {
        return match ($this->validated('status')) {
            'active' => true,
            'inactive' => false,
            default => null,
        };
    }

    public function department(): ?string
    {
        return $this->validated('department');
    }

    public function highlightedOnly(): bool
    {
        return (bool) $this->validated('highlighted', false);
    }
}
