<?php

namespace App\Enums;

enum PaymentType: string
{
    case SELF = 'self';
    case GROUP = 'group';
    case COLLATERAL = 'collateral';
}