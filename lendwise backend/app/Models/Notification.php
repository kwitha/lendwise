<?php

namespace App\Models;

use App\Enums\NotificationChannel;
use App\Enums\NotificationStatus;
use App\Enums\NotificationType;
use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\Relations\MorphTo;

class Notification extends Model
{
    use HasFactory;

    protected $fillable = [
        'user_id',
        'type',
        'channel',
        'recipient_phone',
        'recipient_email',
        'message',
        'status',
        'notifiable_type',
        'notifiable_id',
        'sms_provider_reference',
        'failure_reason',
        'sent_at',
    ];

    protected $casts = [
        'type'    => NotificationType::class,
        'channel' => NotificationChannel::class,
        'status'  => NotificationStatus::class,
        'sent_at' => 'datetime',
    ];

    public function user(): BelongsTo
    {
        return $this->belongsTo(User::class);
    }

    public function notifiable(): MorphTo
    {
        return $this->morphTo;
    }

    public function isSent(): bool 
    {
        return $this->status->value === 'sent';
    }

    public function isFailed(): bool 
    {
        return $this->status->value === 'failed';
    }

    public function isPending(): bool 
    {
        return $this->status->value === 'pending';
    }
}