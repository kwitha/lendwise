<?php

namespace App\Enums;

enum GroupStatus: string
{
    case TRAINING = 'training';
    case ACTIVE = 'active';
    case SUSPENDED = 'suspended';
    case DISSOLVED = ' dissolved';
}