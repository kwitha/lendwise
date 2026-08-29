<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\Relations\HasMany;

class Expense extends Model 
{
    use HasFactory;

    protected $fillable = [
        'meeting_id',
        'description',
        'total_amount',
        'split_among',
        'per_member_share',
        'recorded_by',  
    ];

    protected $casts = [
        'total_amount'      => 'decimal:2',
        'per_member_share'  => 'decimal:2',
    ];

    public function meeting(): BelongsTo 
    {
        return $this->belongsTo(Meeting::class);
    }

    public function recorder(): BelongsTo 
    {
        return $this->belongsTo(User::class, 'recorded_by');
    }

    public function shares(): HasMany 
    {
        return $this->hasMany(ExpenseShare::class);
    }

    public function totalPaid(): float 
    {
        return $this->shares()->sum('amount_paid');
    }

    public function outstandingAmount(): float 
    {
        return max(0,$this->total_amount - $this->totalPaid());
    }

    public function isFullySettled(): bool 
    {
        return $this->shares()->where('is_paid', false)->doesntExist();
    }
}