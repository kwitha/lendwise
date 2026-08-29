<?php

namespace App\Enums;

enum LoanStatus: string
{
    case PENDING = 'pending';
    case APPROVED = 'approved';
    case DISBURSED = 'disbursed';
    case ACTIVE = 'active';
    case  COMPLETED = 'completed';
    case DEFAULTED = 'defaulted';
    case REJECTED = 'rejected';
    case EXPIRED = 'expired';
}