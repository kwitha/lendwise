<?php

namespace App\Http\Requests\Expense;

use Illuminate\Foundation\Http\FormRequest;

class StoreExpenseRequest extends FormRequest
{
    public function authorize(): bool 
    {
        return in_array($this->user()->role->value, ['admin','treasurer']);
    }

    public function rules(): array 
    {
        return [
            'description' => ['required','string','max:200'],
            'total_amount' => ['required','numeric','min:1'],
        ];
    }

    public function messages(): array 
    {
        return [
            'description.required' => 'Expense description is required.',
            'total_amount.required' => 'Expense amount is required.',
            'total_amount.min' => 'Expense amount must be at least KES 1.',
        ];
    }
}