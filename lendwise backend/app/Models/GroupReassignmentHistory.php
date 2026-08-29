<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

class GroupReassignmentHistory extends Model 
{
    use HasFactory;

    protected $fillable = [
        'group_id',
        'old_loan_officer_id',
        'new_loan_officer_id',
        'reassigned_by',
        'reason',
        'reassigned_at',
    ];

    protected $casts = [
        'reassigned_at'  => 'datetime',
    ];

    public function group(): BelongsTo
    {
        return $this->belongsTo(Group::class);
    }

    public function oldLoanOfficer(): BelongsTo
    {
        return $this->belongsTo(LoanOfficer::class, 'old_loan_officer_id');
    }

    public function newLoanOfficer(): BelongsTo
    {
        return $this->belongsTo(LoanOfficer::class, 'new_loan_officer_id');
    }
    
    public function reassignedBy(): BelongsTo
    {
        return $this->belongsTo(User::class, 'reassigned_by');
    }
}