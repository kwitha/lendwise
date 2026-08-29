<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    /**
     * Run the migrations.
     */
    public function up(): void
    {
        Schema::create('group_officer_accesses', function (Blueprint $table) {

            $table->id();

            $table->uuid('leave_batch_id')->nullable();

            $table->foreignId('group_id')
                ->constrained('groups')
                ->cascadeOnDelete();

            $table->foreignId('loan_officer_id')
                ->nullable()
                ->constrained('loan_officers')
                ->nullOnDelete();

            $table->foreignId('original_loan_officer_id')
                ->nullable()
                ->constrained('loan_officers')
                ->nullOnDelete();

            $table->foreignId('granted_by')
                ->constrained('users')
                ->restrictOnDelete();

            $table->text('reason')->nullable();

            $table->timestamp('expires_at')->nullable();

            $table->timestamp('revoked_at')->nullable();

            $table->foreignId('revoked_by')
                ->nullable()
                ->constrained('users')
                ->nullOnDelete();

            $table->timestamps();

            $table->unique(
                ['group_id', 'loan_officer_id', 'leave_batch_id'],
                'goa_unique'
            );

            $table->index('leave_batch_id');
        });
    }

    /**
     * Reverse the migrations.
     */
    public function down(): void
    {
        Schema::dropIfExists('group_officer_accesses');
    }
};