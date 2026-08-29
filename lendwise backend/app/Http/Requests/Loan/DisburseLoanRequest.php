<?php

namespace App\Http\Requests\Loan;

use Illuminate\Foundation\Http\FormRequest;

class DisburseLoanRequest extends FormRequest
{
    public function authorize(): bool
    {
        return $this->user()->role->value === 'admin';
    }
    public function rules(): array 
    {
        return [
            'mpesa_reference' => [
                'required',
                'string',
                'max:100',
            ],
        ];
    }

    public function messages():array 
    {
        return [
            'mpesa_reference.required' => 'M-Pesa transaction reference is required.',
        ];
    }
}