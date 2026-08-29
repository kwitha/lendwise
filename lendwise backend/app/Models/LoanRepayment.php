<?php

namespace App\Models;

use App\Enums\PaymentType;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

class LoanRepayment extends Model
{
    use HasFactory;

    protected $fillable = [
        'loan_id',
        'meeting_id',
        'loan_payment_advice_id',
        'amount_paid',
        'week_number',
        'payment_type',
        'recorded_by',
        'notes',
    ];

    protected $casts = [
        'amount_paid'   => 'decimal:2',
        'payment_type'  => PaymentType::class,
    ];

    public function loan(): BelongsTo
    {
        return $this->belongsTo(Loan::class);
    }

    public function meeting(): BelongsTo
    {
        return $this->belongsTo(Meeting::class);
    }

    public function loanPaymentAdvice(): BelongsTo
    {
        return $this->belongsTo(LoanPaymentAdvice::class);
    }

    public function recorder(): BelongsTo
    {
        return $this->belongsTo(User::class,'recorded_by');
    }
}