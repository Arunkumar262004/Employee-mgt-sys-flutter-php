<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

/**
 * Creates the `employees` table (SPEC §3.1).
 *
 * Only facts are stored. "Years of service" and the green highlight depend on
 * today's date, so they are computed at request time (see App\Models\Employee),
 * never saved in a column that would go stale.
 *
 * Uses only portable column types, so it runs unchanged on PostgreSQL, MySQL and SQLite.
 */
return new class extends Migration
{
    public function up(): void
    {
        Schema::create('employees', function (Blueprint $table) {
            $table->id();                                   // bigint auto-increment primary key
            $table->string('name');
            $table->string('email')->unique();              // also enforced by validation (SPEC R-20)
            $table->string('designation');                  // job title, e.g. "Senior Engineer"
            $table->string('department');
            $table->date('joining_date');                   // date only, no time or timezone
            $table->boolean('is_active')->default(true);    // false once the employee has left
            $table->timestamps();                           // created_at / updated_at

            // The list endpoint always sorts by name.
            $table->index('name');
        });
    }

    /** Rollback: drops the table and all its data. */
    public function down(): void
    {
        Schema::dropIfExists('employees');
    }
};
