<?php

namespace App\Http\Requests\Notification;

use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Rule;

class SendNotificationRequest extends FormRequest
{
    public function authorize(): bool
    {
        return in_array($this->user()->role->value, ['admin', 'loan_officer']);
    }

    public function rules(): array
    {
        return [
            'type' => [
                'required',
                Rule::in([
                    'loan_disbursed',
                    'loan_approved',
                    'loan_rejected',
                    'repayment_due',
                    'repayment_received',
                    'arrears_recorded',
                    'arrears_cleared',
                    'withdrawal_approved',
                    'withdrawal_completed',
                    'meeting_reminder',
                    'general',
                ]),
            ],
            'channel' => [
                'required',
                Rule::in(['sms', 'email', 'both']),
            ],
            'message' => ['required','string', 'min:5','max:500',
            ],
            'recipient_ids' => [
                'required_without:group_id',
                'nullable',
                'array',
            ],
            'recipient_ids.*' => [
                'exists:users,id',
            ],
            'group_id' => [
                'required_without:recipient_ids',
                'nullable',
                'exists:groups,id',
            ],
        ];
    }

    public function messages(): array
    {
        return [
            'type.required'    =>  'Notification type is required.',
            'channel.required' =>   'Notification channel is required.',
            'message.required' =>    'Message is required.',
            'message.max'      =>    'Message cannot exceed 500 characters.',
            'recipient_ids.required_without' => 'Either recipient IDs or a group ID is required.',
            'group_id.required_without' =>  'Either a group ID or recipient IDs is required.',
                ];
    }
}