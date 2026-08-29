<?php

namespace App\Models;

use App\Enums\ArrearStatus;
use App\Enums\RecoveryMethod;
Use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

class Arrear extends Model
{
    use HasFactory;

    protected $fillable = [
        'loan_id',
        'group_id',
        'meeting_id',
        'loan_payment_advice_id',
        'amount',
        'amount_recovered',
        'outstanding',
        'recovery_method',
        'status',
        'cleared_at',
        'notes',
    ];

    protected $casts = [
        'amount'           => 'decimal:2',
        'amount_recovered' => 'decimal:2',
        'outstanding'      => 'decimal:2',
        'recovery_method'  => RecoveryMethod::class,
        'status'           => ArrearStatus::class,
        'cleared_at'       => 'datetime',
    ];

    public function loan(): BelongsTo
    {
        return $this->belongsTo(Loan::class);
    }

    public function group(): BelongsTo
    {
        return $this->belongsTo(Group::class);
    }

    public function meeting(): BelongsTo
    {
        return $this->belongsTo(Meeting::class);
    }

    public function loanPaymentAdvice(): BelongsTo
    {
        return $this->belongsTo(LoanPaymentAdvice::class);
    }

    public function isCleared(): bool
    {
        return $this->status->value === 'cleared';
    }

    public function remainingAmount(): float 
    {
        return max(0, $this->amount - $this->amount_recovered);
    }
}