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
    /** No authentication in this exercise (SPEC §2): everyone may list employees. */
    public function authorize(): bool
    {
        return true;
    }

    /**
     * All parameters are optional. An invalid value (e.g. status=retired)
     * produces a 422 JSON response automatically (SPEC R-31).
     *
     * @return array<string, mixed>
     */
    public function rules(): array
    {
        return [
            'search' => ['nullable', 'string', 'max:100'],
            'status' => ['nullable', Rule::in(['all', 'active', 'inactive'])],
            'department' => ['nullable', 'string', 'max:255'],
            'highlighted' => ['nullable', 'boolean'],
        ];
    }

    // ---- Typed accessors used by the controller --------------------------------

    /** Free-text search term, or null when no search was given. */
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

    /** Department to filter by (matched case-insensitively), or null for all. */
    public function department(): ?string
    {
        return $this->validated('department');
    }

    /** True when only long-serving active employees should be returned. */
    public function highlightedOnly(): bool
    {
        return (bool) $this->validated('highlighted', false);
    }
}
