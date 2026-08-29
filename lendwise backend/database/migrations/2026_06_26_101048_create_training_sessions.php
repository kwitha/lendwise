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
        Schema::create('training_sessions', function (Blueprint $table) {
            $table->id();
            $table->foreignId('group_id')->constrained('groups')->cascadeOnDelete();
            $table->tinyInteger('day_number');
            $table->foreignId('conducted_by')->constrained('users')->restrictOnDelete();
            $table->date('session_date');
            $table->text('topics_covered')->nullable();
            $table->text('notes')->nullable();
            $table->boolean('leaders_elected')->default(false);
            $table->boolean('meeting_day_set')->default(false);
            $table->boolean('rules_explained')->default(false);
            $table->boolean('products_explained')->default(false);
            $table->timestamps();
            $table->unique(['group_id','day_number']);
        });
    }

    /**
     * Reverse the migrations.
     */
    public function down(): void
    {
        Schema::dropIfExists('training_sessions');
    }
};
