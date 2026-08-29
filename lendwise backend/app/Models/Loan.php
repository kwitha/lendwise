<?php 

namespace App\Models;

use App\Enums\LoanStatus;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\Relations\HasMany;
use Illuminate\Database\Eloquent\SoftDeletes;

class Loan extends Model 
{
    use HasFactory,SoftDeletes;

    protected $fillable = [
        'application_number',
        'group_member_id',
        'applied_at_meeting_id',
        'disbursed_at_meeting_id',
        'circle',
        'amount',
        'duration_weeks',
        'interest_rate',
        'total_repayable',
        'weekly_installment',
        'total_paid',
        'outstanding_balance',
        'start_date',
        'end_date',
        'is_circle2_first_application',
        'status',
        'rejection_reason',
        'mpesa_reference',
        'mpesa_sent_at',
    ];

    protected $casts = [
        'status'                => LoanStatus::class,
        'amount'                => 'decimal:2',
        'interest_rate'         => 'decimal:2',
        'total_repayable'       => 'decimal:2',
        'weekly_installment'    => 'decimal:2',
        'total_paid'            => 'decimal:2',
        'outstanding_balance'   => 'decimal:2',
        'start_date'            => 'date',
        'end_date'              => 'date',
        'is_circle2_first_application' => 'boolean',
        'mpesa_sent_at'         => 'datetime',
    ];

    public function groupMember(): BelongsTo 
    {
        return $this->belongsTo(GroupMember::class);
    }

    public function appliedAtMeeting(): BelongsTo 
    {
        return $this->belongsTo(Meeting::class,'apllied_at_meeting_id');
    }

    public function disbursedAtMeeting(): BelongsTo 
    {
        return $this->belongsTo(Meeting::class,'disbursed_at_meeting_id');
    }

    public function approvals(): HasMany 
    {
        return $this->hasMany(LoanApproval::class);
    }

    public function paymentAdvice(): HasMany 
    {
        return $this->hasMany(LoanPaymentAdvice::class)->orderBy('week_number');
    }

    public function repayments(): HasMany 
    {
        return $this->hasMany(LoanRepayment::class);
    }

    public function arrears(): HasMany
    {
        return $this->hasMany(Arrear::class);
    }

    public function isFullyPaid(): bool 
    {
        return $this->outstanding_balance <= 0;
    }

    public function weeksCompleted(): int 
    {
        return $this->paymentAdvice()->where('status', 'paid')->count();
    }

    public function weeksRemaining(): int 
    {
        return $this->paymentAdvice()->whereIn('status', ['pending', 'arrears'])->count();
    }

    public function hasArrears(): bool 
    {
        return $this->arrears()->where('status', 'open')->exists();
    }

    public function nextDueAdvice() 
    {
        return $this->paymentAdvice()->whereIn('status', ['pending', 'arrears'])->orderBy('week_number')->first();
    }

    public function disbursementDeadline()
    {
        return $this->appliedAtMeeting?->closed_at?->addHours(24);
    }

    public function isDisbursementWindowOpen(): bool 
    {
        $deadline = $this->disbursementDeadline();
        return $deadline !== null && now()->lessThan($deadline);
    }
}