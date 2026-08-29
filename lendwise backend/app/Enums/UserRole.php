<?php

namespace App\Enums;

enum UserRole: string
{
    case ADMIN = 'admin';
    case LOAN_OFFICER = 'loan_officer';
    case CHAIRPERSON = 'chairperson';
    case TREASURER = 'treasurer';
    case SECRETARY = 'secretary';
    case MEMBER = 'member';
}