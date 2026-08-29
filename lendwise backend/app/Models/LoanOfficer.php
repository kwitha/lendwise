<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\Relations\HasMany;
use Illuminate\Database\Eloquent\SoftDeletes;

class LoanOfficer extends Model
{
    use HasFactory, SoftDeletes;

    protected $fillable = [
        'user_id',
        'employee_number',
        'hired_date',
    ];

    protected $casts = [
        'hired_date' => 'date',
    ];

    public function user(): BelongsTo
    {
        return $this->belongsTo(User::class);
    }

    public function groups(): HasMany
    {
        return $this->hasMany(Group::class);
    }

    public function accessGrants(): HasMany
    {
        return $this->hasMany(GroupOfficerAccesses::class);
    }

    public function reassignmentHistory(): HasMany
    {
        return $this->hasMany(GroupReassignmentHistory::class, 'new_loan_officer_id');
    }

    public function activeGroupsCount(): int
    {
        return $this->groups()->where('status', 'active')->count();
    }

    public function totalGroupsCount(): int 
    {
        return $this->groups()->count();
    }
}