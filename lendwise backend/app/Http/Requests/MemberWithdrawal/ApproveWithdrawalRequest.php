<?php

namespace App\Http\Requests\MemberWithdrawal;

use Illuminate\Foundation\Http\FormRequest;

class ApproveWithdrawalRequest extends FormRequest
{
    public function authorize(): bool 
    {
        return in_array($this->user()->role->value,['admin','loan_officer',]);
    }

    public function rules(): array 
    {
        return [
            'mpesa_reference' => ['required','string','max:100',],
        ];
    }

    public function messages(): array 
    {
        return [
            'mpesa_reference.required' => 'M-Pesa reference is required to return savings.',
        ];
    }
}