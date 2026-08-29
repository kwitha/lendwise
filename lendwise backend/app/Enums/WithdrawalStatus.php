<?php

namespace App\Enums;

enum WithdrawalStatus: string
{
    case INITIATED = 'initiated';
    case ON_HOLD = 'on_hold';
    case APPROVED = 'approved';
    case COMPLETED = 'completed';
    case CANCELLED = 'cancelled';
}