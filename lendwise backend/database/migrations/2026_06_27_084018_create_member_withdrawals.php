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
        Schema::create('member_withdrawals', function (Blueprint $table) {
            $table->id();
            $table->foreignId('group_member_id')->constrained('group_members')->restrictOnDelete();
            $table->foreignId('initiated_by')->constrained('users')->restrictOnDelete();
            $table->text('reasons');
            $table->boolean('has_active_loan')->default(false);
            $table->boolean('guaranteed_loans_cleared')->default(false);
            $table->boolean('group_has_no_arrears')->default(false);
            $table->boolean('replacement_member_added')->default(false);
            $table->decimal('total_savings_at_withdrawal',12,2)->default(0.00);
            $table->decimal('expense_shares_deducted',10,2)->default(0.00);
            $table->decimal('savings_returned',12,2)->default(0.00);
            $table->string('status')->default('initiated');
            $table->foreignId('approved_by')->constrained('users')->restrictOnDelete();
            $table->timestamp('approved_at')->nullable();
            $table->timestamp('completed_at')->nullable();
            $table->string('mpesa_reference',100);
            $table->timestamps();
        });
    }

    /**
     * Reverse the migrations.
     */
    public function down(): void
    {
        Schema::dropIfExists('member_withdrawals');
    }
};
