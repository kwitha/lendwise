<?php

namespace App\Enums;

enum GroupMemberRole: string
{
    case CHAIRPERSON ='chairperson';
    case TREASURER = 'treasurer';
    case SECRETARY = 'secretary';
    case MEMBER = 'member';
}