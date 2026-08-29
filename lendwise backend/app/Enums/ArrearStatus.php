<?php

namespace App\Enums;

enum ArrearStatus: string
{
    case OPEN = 'open';
    case CLEARED = 'cleared';
}