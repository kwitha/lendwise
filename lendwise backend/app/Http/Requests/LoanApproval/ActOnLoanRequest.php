<?php

namespace App\Http\Requests\LoanApproval;

use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Rule;

class ActOnLoanRequest extends FormRequest
{
    public function authorize(): bool
    {
        return true;
    }
    public function rules(): array 
    {
        return [
            'action' => [
                'required',
                Rule::in(['approved','rejected','undo','change_vote']),
            ],
            'notes' => [
                'required_if:action,rejected',
                'nullable',
                'string',
                'max:500',
            ],
        ];
    }

    public function messages():array 
    {
        return [
            'action.required' => 'Please specify your action.',
            'action.in' => 'Action must be approved,rejected,undo,or change_vote.',
            'notes.required_if' => 'Please provide a reason for rejecting this loan.',
        ];
    }
}