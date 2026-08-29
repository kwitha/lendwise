<?php

namespace App\Http\Requests\Arrear;

use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Rule;

class UpdateArrearRequest extends FormRequest
{
    public function authorize(): bool 
    {
        return in_array($this->user()->role->value, ['admin','loan_officer','treasurer',]);
    }

    public function rules(): array 
    {
        return [
            'recovery_method'  => [
                'required',
                Rule::in(['group_cover', 'collateral','self','pending']),
            ],
            'amount_recovered' => [
                'required',
                'numeric',
                'min:0',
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
            'recovery_method.required'  => 'Recovery method is required.',
            'recovery_method.in'        => 'Recovery method must be group_cover, collateral,self, or pending.',
            'amount_recovered.required' => 'Amount recovered is required.',
            'amount_recovered.min'      => 'Amount recovered cannot be negative.',
        ];
    }
}