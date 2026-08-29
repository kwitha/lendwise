<?php

namespace App\Enums;

enum LoanApproverRole: string
{
    case MEMBER = 'member';
    case CHAIRPERSON = 'chairperson';
    case TREASURER = 'treasurer';
    case SECRETARY = 'secretary';
    case LOAN_OFFICER = 'loan_officer';
    case ADMIN  = 'admin';
}