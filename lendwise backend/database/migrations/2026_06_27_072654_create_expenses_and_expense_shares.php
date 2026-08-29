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
        Schema::create('expenses', function (Blueprint $table) {
            $table->id();
            $table->foreignId('meeting_id')->constrained('meetings')->restrictOnDelete();
            $table->string('description',200);
            $table->decimal('total_amount',10,2);
            $table->unsignedInteger('split_among')->default(0);
            $table->decimal('per_member_share',10,2)->default(0.00);
            $table->foreignId('recorded_by')->constrained('users')->restrictOnDelete();
            $table->timestamps();
        });

        Schema::create('expense_shares', function (Blueprint $table) {
            $table->id();
            $table->foreignId('expense_id')->constrained('expenses')->cascadeOnDelete();
            $table->foreignId('group_member_id')->constrained('group_members')->restrictOnDelete();
            $table->decimal('amount',10,2);
            $table->boolean('is_paid')->default(false);
            $table->decimal('amount_paid',10,2)->default(0.00);
            $table->timestamp('paid_at')->nullable();
            $table->foreignId('paid_recorded_by')->nullable()->constrained('users')->nullOnDelete();
            $table->timestamps();
            $table->unique(['expense_id','group_member_id']);
        });
    }

    /**
     * Reverse the migrations.
     */
    public function down(): void
    {
        Schema::dropIfExists('expense_shares');
        Schema::dropIfExists('expenses');
    }
};
