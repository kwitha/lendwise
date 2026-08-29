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
        Schema::create('loans', function (Blueprint $table) {
            $table->id();
            $table->string('application_number',50)->unique();
            $table->foreignId('group_member_id')->constrained('group_members')->restrictOnDelete();
            $table->foreignId('applied_at_meeting_id')->constrained('meetings')->restrictOnDelete();
            $table->foreignId('disbursed_at_meeting_id')->nullable()->constrained('meetings')->restrictOnDelete();
            $table->tinyInteger('circle');
            $table->decimal('amount',10,2);
            $table->tinyInteger('duration_weeks');
            $table->decimal('interest_rate',5,2);
            $table->decimal('total_repayable',10,2);
            $table->decimal('weekly_installment',10,2);
            $table->decimal('total_paid',10,2)->default(0.00);
            $table->decimal('outstanding_balance',10,2)->default(0.00);
            $table->date('start_date');
            $table->date('end_date');
            $table->boolean('is_circle2_first_application')->default(false);
            $table->string('status')->default('pending');
            $table->text('rejected_reason')->nullable();
            $table->string('mpesa_reference', 100);
            $table->timestamp('mpesa_sent_at');
            $table->timestamps();
            $table->softDeletes();
        });
    }

    /**
     * Reverse the migrations.
     */
    public function down(): void
    {
        Schema::dropIfExists('loans');
    }
};
