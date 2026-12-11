<?php

namespace Database\Factories;

use App\Models\Employee;
use Illuminate\Database\Eloquent\Factories\Factory;

/**
 * @extends Factory<Employee>
 */
class EmployeeFactory extends Factory
{
    protected $model = Employee::class;

    public function definition(): array
    {
        return [
            'name' => fake()->name(),
            'email' => fake()->unique()->safeEmail(),
            'designation' => fake()->randomElement([
                'Software Engineer', 'Senior Engineer', 'QA Analyst', 'Product Manager', 'HR Executive',
            ]),
            'department' => fake()->randomElement(['Engineering', 'Product', 'HR', 'Sales', 'Finance']),
            'joining_date' => fake()->dateTimeBetween('-12 years', 'now')->format('Y-m-d'),
            'is_active' => true,
        ];
    }

    public function inactive(): static
    {
        return $this->state(fn () => ['is_active' => false]);
    }

    public function joinedOn(string $date): static
    {
        return $this->state(fn () => ['joining_date' => $date]);
    }
}
