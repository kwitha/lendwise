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
        Schema::create('group_reassignment_history', function (Blueprint $table) {
            $table->id();
            $table->foreignId('group_id')->constrained('groups')->cascadeOnDelete();
            $table->foreignId('old_loan_officer_id')->nullable()->constrained('loan_officers')->nullOnDelete();
            $table->foreignId('new_loan_officer_id')->nullable()->constrained('loan_officers')->nullOnDelete();
            $table->foreignId('reassigned_by')->constrained('users')->restrictOnDelete();
            $table->text('reason')->nullable();
            $table->timestamp('reassigned_at')->useCurrent() ;           
            $table->timestamps();
        });
    }

    /**
     * Reverse the migrations.
     */
    public function down(): void
    {
        Schema::dropIfExists('group_reassignment_history');
    }
};
