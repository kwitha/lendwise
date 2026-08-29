<?php 

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

class ExpenseShare extends Model 
{
    use HasFactory;

    protected $fillable = [
        'expense_id',
        'group_member_id',
        'amount',
        'is_paid',
        'amount_paid',
        'paid_at',
        'paid_recorder_by',
    ];

    protected $casts = [
        'amount'     => 'decimal:2',
        'amount_paid'=> 'decimal:2',
        'is_paid'    => 'boolean',
        'paid_at'    => 'datetime',
    ];

    public function expense(): BelongsTo 
    {
        return $this->belongTo(Expense::class);
    }

    public function groupMember(): BelongsTo 
    {
        return $this->belongsTo(GroupMember::class);
    }

    public function paidRecorder(): BelongsTo 
    {
        return $this->belongsTo(User::class, 'paid_recorded_by');
    }
}