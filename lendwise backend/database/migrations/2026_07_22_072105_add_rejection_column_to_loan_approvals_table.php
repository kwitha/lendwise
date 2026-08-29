<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
   
    public function up(): void
    {
        Schema::table('loan_approvals', function (Blueprint $table) {
            $table->timestamp('rejected_at')->nullable()->after('acted_at');
            $table->timestamp('undo_deadline')->nullable()->after('rejected_at');
            $table->boolean('was_undone')->default(false)->after('undo_deadline');
        });
    }

   
    public function down(): void
    {
        Schema::table('loan_approvals', function (Blueprint $table) {
            $table->dropColumn([
                'rejected_at',
                'undo_deadline',
                'was_undone'
            ]);
        });
    }
};
