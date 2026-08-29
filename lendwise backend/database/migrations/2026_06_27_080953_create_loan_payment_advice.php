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
        Schema::create('loan_payment_advice', function (Blueprint $table) {
            $table->id();
            $table->foreignId('loan_id')->constrained('loans')->cascadeOnDelete();
            $table->tinyInteger('week_number');
            $table->date('due_date');
            $table->decimal('amount_due',10,2);
            $table->decimal('amount_paid',10,2)->default(0.00);
            $table->decimal('shortfall',10,2)->default(0.00);
            $table->string('status')->default('pending');
            $table->foreignId('paid_at_meeting_id')->nullable()->constrained('meetings')->nullOnDelete();
            $table->timestamps();
            $table->unique(['loan_id','week_number']);
            $table->index(['due_date','status']);
        });
    }

    /**
     * Reverse the migrations.
     */
    public function down(): void
    {
        Schema::dropIfExists('loan_payment_advice');
    }
};
