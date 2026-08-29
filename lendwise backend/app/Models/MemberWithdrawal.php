<?php

namespace App\Models;

use App\Enums\WithdrawalStatus;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

class MemberWithdrawal extends Model 
{
    use HasFactory;

    protected $fillable = [
        'group_member_id',
        'initiated_by',
        'reason',
        'has_active_loan',
        'guaranteed_loans_cleared',
        'group_has_no_arrears',
        'replacement_member_added',
        'total_savings_at_withdrawal',
        'expense_shares_deducted',
        'savings_returned',
        'status',
        'approved_by',
        'approved_at',
        'completed_at',
        'mpesa_reference',
    ];

    protected $casts = [
        'status'                      => WithdrawalStatus::class,
        'has_active_loan'             => 'boolean',
        'guaranteed_loans_cleared'    => 'boolean',
        'group_has_no_arrears'        => 'boolean',
        'replacement_member_added'    => 'boolean',
        'total_savings_at_withdrawal' => 'decimal:2',
        'expense_shares_deducted'     => 'decimal:2',
        'savings_returned'            => 'decimal:2',
        'approved_at'                 => 'datetime',
        'completed_at'                => 'datetime',
    ];

    public function groupMember(): BelongsTo
    {
        return $this->belongsTo(GroupMember::class);
    }

    public function initiatedBy(): BelongsTo
    {
        return $this->belongsTo(User::class, 'initiated_by');
    }

    public function approvedBy(): BelongsTo
    {
        return $this->belongsTo(User::class,'approved_by');
    }

    public function allConditionsMet(): bool
    {
        return $this->has_active_loan && $this->guaranteed_loans_cleared && $this->group_has_no_arrears && $this->replacement_member_added;
    }

    public function isOnHold(): bool 
    {
        return $this->status->value === 'on_hold';
    }

    public function pendingConditions(): array 
    {
        $pending = [];

        if ($this->has_active_loan) {
            $pending[] = 'Member has an active loan that must be repaid.';
        }

        if (!$this->guaranteed_loans_cleared) {
            $pending[] = 'Member has guaranteed active loans for other members.';
        }

        if (!$this->group_has_no_arrears) {
            $pending[] = 'Group has outstanding arrears.';
        }

        if (!$this->replacement_member_added) {
            $pending[] = 'Replacement member has not been confirmed.';
        }

        return $pending;
    }
}