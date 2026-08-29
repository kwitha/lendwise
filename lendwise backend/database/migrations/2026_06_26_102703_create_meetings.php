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
        Schema::create('meetings', function (Blueprint $table) {
            $table->id();
            $table->foreignId('group_id')->constrained('groups')->restrictOnDelete();
            $table->date('meeting_date');
            $table->unsignedInteger('meeting_number');
            $table->string('status')->default('scheduled');
            $table->boolean('disbursement_allowed')->default(false);
            $table->decimal('total_savings_collected',12,2)->default(0.00);
            $table->decimal('total_repayments_collected',12,2)->default(0.00);
            $table->decimal('total_expenses',12,2)->default(0.00);
            $table->text('minutes')->nullable();
            $table->foreignId('recorded_by')->constrained('users')->restrictOnDelete();
            $table->timestamp('started_at')->nullable();
            $table->timestamp('closed_at')->nullable();
            $table->timestamps();
            $table->unique(['group_id','meeting_date']);
        });
    }

    /**
     * Reverse the migrations.
     */
    public function down(): void
    {
        Schema::dropIfExists('meetings');
    }
};
