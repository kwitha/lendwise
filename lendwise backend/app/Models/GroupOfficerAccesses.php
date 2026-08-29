<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

class GroupOfficerAccesses extends Model
{
    use HasFactory;

    protected $fillable = [
        'leave_batch_id',
        'group_id',
        'loan_officer_id',
        'original_loan_officer_id',
        'granted_by',
        'reason',
        'expires_at',
        'revoked_at',
        'revoked_by',
    ];

    protected $casts = [
        'expires_at'    => 'datetime',
        'revoked_at'    => 'datetime',
    ];

    public function group(): BelongsTo
    {
        return $this->belongsTo(Group::class);
    }

    public function loanOfficer(): BelongsTo
    {
        return $this->belongsTo(LoanOfficer::class);
    }

    public function originalLoanOfficer(): BelongsTo
    {
        return $this->belongsTo(LoanOfficer::class, 'original_loan_officer_id');
    }

    public function grantedBy(): BelongsTo
    {
        return $this->belongsTo(User::class,'granted_by');
    }

    public function revokedBy(): BelongsTo
    {
        return $this->belongsTo(User::class,'revoked_by');
    }

    public function isActive(): bool 
    {
        return $this->revoked_at === null && ($this->expires_at === null || now()->lessThan($this->expires_at));
    }

    public function isExpired(): bool 
    {
        return $this->expires_at !== null && now()->greaterThan($this->expires_at);
    }
}