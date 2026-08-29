<?php

namespace App\Enums;

enum PaymentAdviceStatus: string
{
    case PENDING = 'pending';
    case APPROVED = 'approved';
    case REJECTED = 'rejected';
    case RUNNING = 'running';
    case COMPLETED = 'completed';
    case ARREARS = 'arrears';
}