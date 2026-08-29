<?php

namespace App\Enums;

enum NotificationType: string
{
    case LOAN_APPKICATION = 'loan_application';
    case LOAN_APPROVAL = 'loan_approval';
    case LOAN_DISBURSED = 'loan_disbursed';
    case LOAN_REJECTED = 'loan_rejected';
    case REPAYMENT_DUE = 'repayment_due';
    case REPAYMENT_RECEIVED = 'repayment_received';
    case ARREARS_RECORDED = 'arrears_recorded';
    case ARREARS_CLEARED = 'arrears_cleared';
    case WITHDRAWAL_APPROVED = 'withdrawal_approved';
    case WITHDRAWAL_COMPLETED = 'withdrawal_completed';
    case MEETING_REMINDER = 'meeting_reminder';
    case GENERAL = 'general';
}