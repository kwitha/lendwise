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
        Schema::create('group_members', function (Blueprint $table) {
            $table->id();
            $table->foreignId('group_id')->constrained('groups')->restrictOnDelete();
            $table->foreignId('user_id')->constrained('users')->restrictOnDelete();
            $table->string('group_role')->default('member');
            $table->string('business_name',200);
            $table->string('business_permit_number',100)->nullable();
            $table->text('business_description')->nullable();
            $table->string('business_location')->nullable();
            $table->decimal('estimated_business_capital',12,2);
            $table->text('home_address')->nullable();
            $table->text('collateral_description')->nullable();
            $table->json('collaterial_photos')->nullable();
            $table->boolean('registration_fee_paid')->default(false);
            $table->date('registration_fee_paid_at');
            $table->decimal('registration_fee_amount', 8,2)->default(500.00);
            $table->decimal('total_savings',12,2)->default(0.00);
            $table->tinyInteger('current_circle')->default(1);
            $table->boolean('circle2_first_application_done')->default(false);
            $table->string('status')->default('pending');
            $table->date('joined_at');
            $table->date('left_at')->nullable();
            $table->text('withdrawal_reason')->nullable();
            $table->timestamps();
            $table->softDeletes();
            $table->unique(['group_id','user_id']);
        });
    }

    /**
     * Reverse the migrations.
     */
    public function down(): void
    {
        Schema::dropIfExists('group_members');
    }
};
