<?php

namespace App\Models;

use App\Enums\PaymentAdviceStatus;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\Relations\HasMany;

class LoanPaymentAdvice extends Model 
{
    use HasFactory;

    protected $fillable = [
        'loan_id',
        'week_number',
        'due_date',
        'amount_due',
        'amount_paid',
        'shortfall',
        'status',
        'paid_at_meeting_id',
        'paid_at',
    ];

    protected $casts = [
        'status'      => PaymentAdviceStatus::class,
        'due_date'    => 'date',
        'amount_due'  => 'decimal:2',
        'amount_paid' => 'decimal:2',
        'shortfall'   => 'decimal:2',
        'paid_at'     => 'datetime',
    ];

    public function loan(): BelongsTo 
    {
        return $this->belongsTo(Loan::class);
    }

    public function paidAtMeeting(): BelongsTo 
    {
        return $this->belongsTo(Meeting::class, 'paid_at_meeting_id');
    }

    public function repayments(): HasMany
    {
        return $this->hasMany(LoanRepayment::class);
    }

    public function arrear(): HasMany 
    {
        return $this->hasMany(Arrear::class);
    }

    public function isOverdue(): bool 
    {
        return $this->due_date->isPast() && !in_array($this->status->value,['paid']);
    }

    public function remainingAmount(): float 
    {
        return max(0, $this->amount_due - $this->amount_paid);
    }
}