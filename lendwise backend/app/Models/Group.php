<?php

namespace App\Models;

use App\Enums\GroupStatus;
use App\Enums\MeetingDay;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\Relations\HasMany;
use Illuminate\Database\Eloquent\SoftDeletes;

class Group extends Model 
{
    use HasFactory,SoftDeletes;

    protected $fillable = [
        'loan_officer_id',
        'name',
        'meeting_day',
        'meeting_time',
        'meeting_venue',
        'circle_level',
        'status',
        'formed_at',
        'training_completed_at',
        'has_arrears',
    ];

    protected $casts = [
        'meeting_day'            => MeetingDay::class,
        'status'                 => GroupStatus::class,
        'formed_at'              => 'date',
        'training_completed_at'  => 'date',
        'has_arrears'            => 'boolean',
    ];

    public function loanOfficer(): BelongsTo 
    {
        return $this->belongsTo(LoanOfficer::class);
    }

    public function members(): HasMany 
    {
        return $this->hasMany(GroupMember::class);
    }

    public function activeMembers(): HasMany 
    {
        return $this->hasMany(GroupMember::class)->where('status', 'active');
    }

    public function trainingSessions(): HasMany 
    {
        return $this->hasMany(TrainingSession::class);
    }

    public function meetings(): HasMany 
    {
        return $this->hasMany(Meeting::class);
    }

    public function arrears(): HasMany 
    {
        return $this->hasMany(Arrear::class);
    }

    public function openArrears(): HasMany
    {
        return $this->hasMany(Arrear::class)->where('status', 'open');
    }

    public function accessGrants(): HasMany 
    {
        return $this->hasMany(GroupOfficerAccesses::class);
    }

    public function reassignmentHistory(): HasMany 
    {
        return $this->hasMany(GroupReassignmentHistory::class);
    }

    public function activeLoans() 
    {
        return Loan::whereHas('groupMember', fn($q) => $q->where('group_id', $this->id))->where('status', ['active','disbursed']);
    }

    public function isTrainingComplete(): bool 
    {
        return $this->trainingSessions()->count() === 3 && $this->trainingSessions()
                 ->where('day_number', 3)
                 ->where('leaders_elected', true)
                 ->where('meeting_day_set', true)
                 ->where('rules_explained', true)
                 ->where('products_explained', true)
                 ->exists();   
    }

    public function activeMemberCount(): int 
    {
        return $this->members()->where('status', 'active')->count();
    }

    public function hasLeaders(): bool 
    {
        return $this->members()->whereIn('group_role', ['chairperson', 'treasurer','secretary'])->count() === 3;
    }

    public function canDisburseLoan(): bool 
    {
        return $this->status->value === 'active' && !$this->has_arrears;
    }
}