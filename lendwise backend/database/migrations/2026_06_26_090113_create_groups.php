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
        Schema::create('groups', function (Blueprint $table) {
            $table->id();
            $table->foreignId('loan_officer_id')->nullable()->constrained('loan_officers')->nullOnDelete();
            $table->string('name');
            $table->string('meeting_day');
            $table->time('meeting_time');
            $table->string('meeting_venue');
            $table->tinyInteger('circle_level')->default(1);
            $table->string('status')->default('active');
            $table->date('formed_at');
            $table->date('training_completed_at');
            $table->boolean('has_arrears')->default(false);
            $table->timestamps();
            $table->softDeletes();
        });
    }

    /**
     * Reverse the migrations.
     */
    public function down(): void
    {
        Schema::dropIfExists('groups');
    }
};
