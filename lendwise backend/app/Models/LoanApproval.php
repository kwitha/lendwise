<?php 

namespace App\Models;

use App\Enums\ApprovalStatus;
use App\Enums\LoanApproverRole;
use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

class LoanApproval extends Model
{
    use HasFactory;

    protected $fillable = [
        'loan_id',
        'approver_id',
        'approver_role',
        'status',
        'notes',
        'acted_at',
        'rejected_at',
        'undo_deadline',
        'was_undone',
    ];

    protected $casts = [
        'approver_role'    => LoanApproverRole::class,
        'status'           => ApprovalStatus::class,
        'acted_at'         => 'datetime',
        'rejected_at'      => 'datetime',
        'undo_deadline'    => 'datetime',
        'was_undone'       => 'boolean',
    ];

    public function loan(): BelongsTo 
    {
        return $this->belongsTo(Loan::class);
    }

    public function approver(): BelongsTo 
    {
        return $this->belongsTo(User::class,'approver_id');
    }

    public function canUndo(): bool 
    {
        return $this->status->value === 'rejected' && $this->undo_deadline !== null && now()->lessThan($this->undo_deadline);
    }

    public function minutesUntikUndoExpires(): float 
    {
        if (!this->undo_deadline) return 0;
        return max(0,round(now()->diffInSeconds($this->undo_deadline) / 60,1));
    }
}