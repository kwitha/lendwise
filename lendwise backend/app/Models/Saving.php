<?php 

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

class Saving extends Model 
{
    use HasFactory;

    protected $fillable = [
        'meeting_id',
        'group_member_id',
        'amount',
        'is_present',
        'running_balance',
        'recorded_by',
    ];

    protected $casts = [
        'amount'          => 'decimal:2',
        'running_balance' => 'decimal:2',
        'is_present'      => 'boolean',
    ];

    public function meeting(): BelongsTo 
    {
        return $this->belongsTo(Meeting::class);
    }

    public function groupMember(): BelongsTo 
    {
        return $this->belongsTo(GroupMember::class);
    }

    public function recorder(): BelongsTo 
    {
        return $this->belongsTo(User::class, 'recorded_by');
    }
}