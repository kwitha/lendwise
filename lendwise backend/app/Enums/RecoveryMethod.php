<?php

namespace App\Enums;

enum RecoveryMethod: string
{
    case GROUPCOVER = 'group cover';
    case COLLATERAL = 'collateral';
    case SELF = 'self';
    case GUARANTOR = 'guarantor';
    case PENDING = 'pending';

}