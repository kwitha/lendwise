<?php 

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

class TrainingSession extends Model 
{
    use HasFactory;

    protected $fillable = [
        'group_id',
        'day_number',
        'conducted_by',
        'session_date',
        'topics_covered',
        'notes',
        'leaders_elected',
        'meeting_day_set',
        'rules_explained',
        'products_explained',
    ];

    protected $casts = [
        'session_date'       => 'date',
        'leaders_elected'    => 'boolean',
        'meeting_day_set'    => 'boolean',
        'rules_explained'    => 'boolean',
        'products_explained' => 'boolean',
    ];

    public function group(): BelongsTo 
    {
        return $this->belongsTo(Group::class);
    }

    public function conductor(): BelongsTo 
    {
        return $this->belongsTo(User::class, 'conducted_by');
    }

    public function isDay3ChecklistCompleted(): bool 
    {
        return $this->day_number === 3 && $this->leaders_elected && $this->meeting_day_set && $this->rules_explained && $this->products_explained;
    }
    
}