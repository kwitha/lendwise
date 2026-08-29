<?php

namespace App\Http\Requests\Saving;

use Illuminate\Foundation\Http\FormRequest;

class RecordSavingRequest extends FormRequest
{
    public function authorize(): bool 
    {
        return in_array($this->user()->role->value,[
            'admin',
            'loan_officer',
            'treasurer',
        ]);
    }

    public function rules(): array 
    {
        return [
            'amount' => [
                'required',
                'numeric',
                'min:100',
            ],
        ];
    }

    public function message(): array 
    {
        return [
            'amount.required' => 'Saving amount is required.',
            'amount.numeric' => 'Saving amount must be a number.',
            'amount.min' => 'Minimum saving amount is KES 100.',
        ];
    }
}