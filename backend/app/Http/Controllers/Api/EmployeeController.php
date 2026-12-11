<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Http\Requests\EmployeeIndexRequest;
use App\Http\Requests\EmployeeRequest;
use App\Http\Resources\EmployeeResource;
use App\Models\Employee;
use Carbon\CarbonImmutable;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Resources\Json\AnonymousResourceCollection;
use Illuminate\Http\Response;

class EmployeeController extends Controller
{
    /**
     * GET /api/employees: employees sorted by name, optionally searched / filtered,
     * plus summary meta (SPEC R-5..R-7, R-27..R-31).
     */
    public function index(EmployeeIndexRequest $request): AnonymousResourceCollection
    {
        $asOf = CarbonImmutable::today();
        $active = $request->activeFilter();

        $employees = Employee::query()
            ->search($request->search())
            ->inDepartment($request->department())
            ->when($active !== null, fn ($q) => $q->where('is_active', $active))
            ->orderBy('name')
            ->orderBy('id')
            ->get();

        // The "highlighted" filter reuses the model rule, so it can never disagree
        // with is_long_serving_active (SPEC R-4, R-30).
        if ($request->highlightedOnly()) {
            $employees = $employees
                ->filter(fn (Employee $e) => $e->isLongServingActive($asOf))
                ->values();
        }

        return EmployeeResource::collection($employees)->additional([
            'meta' => [
                'total' => Employee::query()->count(),
                'matched' => $employees->count(),
                'long_serving_active' => $employees
                    ->filter(fn (Employee $e) => $e->isLongServingActive($asOf))
                    ->count(),
                'departments' => Employee::query()
                    ->distinct()
                    ->orderBy('department')
                    ->pluck('department')
                    ->all(),
                'long_service_threshold_years' => Employee::LONG_SERVICE_YEARS,
                'as_of' => $asOf->toDateString(),
            ],
        ]);
    }

    /**
     * POST /api/employees: create; 201 with the new employee (SPEC R-17).
     */
    public function store(EmployeeRequest $request): JsonResponse
    {
        $employee = Employee::query()->create($request->validated());

        return (new EmployeeResource($employee->refresh()))
            ->response()
            ->setStatusCode(Response::HTTP_CREATED);
    }

    /**
     * GET /api/employees/{id}: one employee; unknown id -> JSON 404 (SPEC R-8, R-9).
     */
    public function show(Employee $employee): EmployeeResource
    {
        return new EmployeeResource($employee);
    }

    /**
     * PUT|PATCH /api/employees/{id}: full or partial update (SPEC R-18).
     */
    public function update(EmployeeRequest $request, Employee $employee): EmployeeResource
    {
        $employee->update($request->validated());

        return new EmployeeResource($employee->refresh());
    }

    /**
     * DELETE /api/employees/{id}: permanent delete; 204 (SPEC R-19).
     */
    public function destroy(Employee $employee): Response
    {
        $employee->delete();

        return response()->noContent();
    }
}
