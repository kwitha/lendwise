<?php

namespace App\Http\Requests\LoanRepayment;

use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Rule;

class RecordRepaymentRequest extends FormRequest
{
    public function authorize(): bool 
    {
        return in_array($this->user()->role->value, ['admin','loan_officer','treasurer',]);
    }

    public function rules(): array 
    {
        return [
            'loan_id' => [
                'required',
                'exists:loans,id',
            ],
            'amount_paid' => [
                'required',
                'numeric',
                'min:1',
            ],
            'payment_type' => [
                'required',
                Rule::in(['self','group', 'collareral']),
            ],
            'notes' => [
                'nullable',
                'string',
                'max:500',
            ],
        ];
    }

    public function messages(): array 
    {
        return [
            'loan_id.required'  => 'Loan ID is required.',
            'loan_id.exists'  => 'Loan not found.',
            'amount_paid.required'  => 'Amount paid is required.',
            'amount_paid.min'  => 'Amount paid must be at least KES 1.',
            'payment_type.required'  => 'Payment type is required.',
            'Payment_type.in'  => 'Payment type must be self, group, or collateral.',
        ];
    }
}