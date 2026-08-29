<?php

namespace App\Models;

use App\Enums\UserRole;
use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Relations\HasMany;
use Illuminate\Database\Eloquent\Relations\HasOne;
use Illuminate\Database\Eloquent\SoftDeletes;
use Illuminate\Foundation\Auth\User as Authenticatable;
use Illuminate\Notifications\Notifiable;
use Illuminate\Notifications\Notification;
use Laravel\Sanctum\HasApiTokens;

class User extends Authenticatable
{
    
    use HasApiTokens, HasFactory, Notifiable, SoftDeletes;

   
    protected $fillable = [
        'name',
        'email',
        'password',
        'role',
        'phone',
        'mpesa_number',
        'id_number',
        'profile_photo',
        'is_active',
        'email_verified_at',
    ];

    protected $hidden = [
        'password',
        'remember_token',
    ];

    
    protected $casts = [
        'role'              => UserRole::class,
        'is_active'         => 'boolean',
        'email_verified_at' => 'datetime',
        'password'          => 'hashed',
    ];


    public function loanOfficer(): HasOne
    {
        return $this->hasOne(loanOfficer::class);
    }

    public function groupMember(): HasMany
    {
        return $this->hasMany(GroupMember::class);
    }
    public function notifications(): HasMany
    {
        return $this->hasMany(Notification::class);
    }

    public function loanApprovals(): HasMany 
    {
        return $this->hasMany(LoanApproval::class, 'approver_id');
    }

    public function recordedSavings(): HasMany 
    {
        return $this->hasMany(Saving::class, 'recorded_by');
    }

    public function recordedExpenses(): HasMany 
    {
        return $this->hasMany(Expense::class, 'recorded_by');
    }

    public function recordedRepayments(): HasMany 
    {
        return $this->hasMany(LoanRepayment::class, 'recorded_by');
    }

    public function initiatedWithdrawals(): HasMany 
    {
        return $this->hasMany(MemberWithdrawal::class, 'initiated_by');
    }

    public function approvedWithdrawals(): HasMany 
    {
        return $this->hasMany(MemberWithdrawal::class, 'approved_by');
    }

    public function conductedTrainingSessions(): HasMany 
    {
        return $this->hasMany(TrainingSession::class, 'conducted_by');
    }

    public function recordedMeetings(): HasMany 
    {
        return $this->hasMany(Meeting::class, 'recorded_by');
    }

    public function isAdmin(): bool 
    {
        return $this->role === UserRole::Admin;
    }

    public function isLoanOfficer(): bool 
    {
        return $this->role === UserRole::loanOfficer;
    }

    public function isMember(): bool 
    {
        return in_array($this->role, [
            UserRole::Member,
            UserRole::Chairperson,
            UserRole::Treasurer,
            UserRole::Secretary,
        ]);
    }

    public function isGroupLeader(): bool
    {
        return in_array($this->role, [
            UserRole::Chairperson,
            UserRole::Treasurer,
            UserRole::Secretary,
        ]);
    }
}
