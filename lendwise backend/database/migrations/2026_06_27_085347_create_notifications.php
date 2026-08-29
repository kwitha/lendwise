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
        Schema::create('notifications', function (Blueprint $table) {
            $table->id();
            $table->foreignId('user_id')->constrained('users')->cascadeOnUpdate();
            $table->string('type');
            $table->string('channel')->default('both');
            $table->string('recipient_phone',20)->nullable();
            $table->string('recipient_email',150)->nullable();
            $table->text('message');
            $table->string('status')->default('pending');
            $table->string('notifiable_type')->nullable();
            $table->unsignedInteger('notifiable_id')->nullable();
            $table->string('sms_provider_reference',100)->nullable();
            $table->text('failure_reason')->nullable();
            $table->timestamp('sent_at')->nullable();
            $table->timestamps();
            $table->index(['notifiable_type','notifiable_id']);
            $table->index(['status','channel']);
        });
    }

    /**
     * Reverse the migrations.
     */
    public function down(): void
    {
        Schema::dropIfExists('notifications');
    }
};
