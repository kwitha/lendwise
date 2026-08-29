<?php 

namespace App\Models;

use App\Enums\MeetingStatus;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\Relations\HasMany;

class Meeting extends Model 
{
    use HasFactory;

    protected $fillable = [
        'group_id',
        'meeting_date',
        'meeting_number',
        'status',
        'disbursement_allowed',
        'total_savings_collected',
        'total_repayments_collected',
        'total_expenses',
        'minutes',
        'recorded_by',
        'started_at',
        'closed_at',
    ];

    protected $casts = [
        'meeting_date'               => 'date',
        'status'                     => MeetingStatus::class,
        'disbursement_allowed'       => 'boolean',
        'total_savings_collected'    => 'decimal:2',
        'total_repayments_collected' => 'decimal:2',
        'total_expenses'             => 'decimal:2',
        'started_at'                 => 'datetime',
        'closed_at'                  => 'datetime',
    ];

    public function group(): BelongsTo 
    {
        return $this->belongsTo(Group::class);
    }

    public function recorder(): BelongsTo 
    {
        return $this->belongsTo(User::class, 'recorded_by');
    }

    public function savings(): HasMany 
    {
        return $this->hasMany(Saving::class);
    }

    public function expenses(): HasMany 
    {
        return $this->hasMany(Expense::class);
    }

    public function loans(): HasMany 
    {
        return $this->hasMany(Loan::class, 'applied_at_meeting_id');
    }

    public function disbursedLoans(): HasMany 
    {
        return $this->hasMany(Loan::class, 'disbursed_at_meeting_id');
    }

    public function repayments(): HasMany 
    {
        return $this->hasMany(LoanRepayment::class);
    }

    public function arrears(): HasMany 
    {
        return $this->hasMany(Arrear::class);
    }

    public function allMembersSaved(): bool 
    {
        return $this->savings()->where('is_present', false)->exists();
    }

    public function disbursementDeadline() 
    {
        return $this->closed_at?->addHours(24);
    }

    public function isDisbursementWindowOpen(): bool 
    {
        return $this->closed_at !== null && now()->lessThan($this->disbursementDeadline());
    }

    public function hoursRemainingForDisbursement(): float 
    {
        if (!$this->closed_at) return 0;
        return max(0, round(
            now()->diffInMinutes($this->disbursementDeadline()) / 60, 1
        ));
    }
}