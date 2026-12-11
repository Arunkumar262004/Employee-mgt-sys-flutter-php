<?php

namespace Database\Factories;

use App\Models\Employee;
use Illuminate\Database\Eloquent\Factories\Factory;

/**
 * Builds fake employees for tests.
 *
 * Usage: Employee::factory()->inactive()->joinedOn('2018-03-01')->create();
 *
 * @extends Factory<Employee>
 */
class EmployeeFactory extends Factory
{
    protected $model = Employee::class;

    /**
     * Default attributes: a random, *active* employee who joined in the last 12 years.
     *
     * @return array<string, mixed>
     */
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

    /** State: the employee has left (is_active = false). */
    public function inactive(): static
    {
        return $this->state(fn () => ['is_active' => false]);
    }

    /** State: a fixed joining date ("YYYY-MM-DD"), for testing the 5-year rule. */
    public function joinedOn(string $date): static
    {
        return $this->state(fn () => ['joining_date' => $date]);
    }
}
