<?php

namespace App\Models;

use App\Enums\GroupMemberRole;
use App\Enums\MemberStatus;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\Relations\HasMany;
use Illuminate\Database\Eloquent\SoftDeletes;

class GroupMember extends Model 
{
    use HasFactory, SoftDeletes;

    protected $fillable = [
        'group_id',
        'user_id',
        'group_role',
        'business_name',
        'business_permit_number',
        'business_description',
        'business_location',
        'estimated_business_capital',
        'home_address',
        'collateral_description',
        'collateral_photos',
        'registration_fee_paid',
        'registration_fee_paid_at',
        'registration_fee_amount',
        'total_savings',
        'current_circle',
        'circle2_first_application_done',
        'status',
        'joined_at',
        'left_at',
        'withdrawal_reason',
    ];

    protected $casts = [
        'group_role'                     => GroupMemberRole::class,
        'status'                         => MemberStatus::class,
        'collateral_photos'              => 'array',
        'registration_fee_paid'          => 'boolean',
        'circle2_first_application_done' => 'boolean',
        'registration_fee_paid_at'       => 'date',
        'joined_at'                      => 'date',
        'left_at'                        => 'date',
        'total_savings'                  => 'decimal:2',
        'estimated_business_capital'     => 'decimal:2',
        'registration_fee_amount'        => 'decimal:2',
    ];

    public function user(): BelongsTo 
    {
        return $this->belongsTo(User::class);
    }

    public function group(): BelongsTo
    {
        return $this->belongsTo(Group::class);
    }

    public function loans(): HasMany 
    {
        return $this->hasMany(Loan::class);
    }

    public function activeLoan() 
    {
        return $this->hasOne(Loan::class)->whereIn('status', ['pending', 'approved']);
    }

    public function savings(): HasMany 
    {
        return $this->hasMany(Saving::class);
    }

    public function expenseShares(): HasMany
    {
        return $this->hasMany(ExpenseShare::class);
    }

    public function withdrawals(): HasMany 
    {
        return $this->hasMany(MemberWithdrawal::class);
    }

    public function hasActiveLoan(): bool 
    {
        return $this->loans()->whereIn('status', ['pending', 'approved','active'])->exists();
    }

    public function qualifiesForCircle1(): bool 
    {
        return $this->total_savings >= 500 && $this->status->value === 'active';
    }

    public function qualifiesForCircle2(): bool 
    {
        return $this->total_savings >= 600 && $this->current_circle >= 2 && $this->status->value === 'active';
    }

    public function outstandingExpenseShares(): float 
    {
        return $this->expenseShares()->where('is_paid', false)->sum('amount');
    }

    public function netSavingsOnWithdrawal(): float 
    {
        return max(0, $this->total_savings - $this->outstandingExpenseShares());
    }

    public function isLeader(): bool 
    {
        return in_array($this->group_role->value, ['chairperson', 'treasurer', 'secretary',]);
    }
}