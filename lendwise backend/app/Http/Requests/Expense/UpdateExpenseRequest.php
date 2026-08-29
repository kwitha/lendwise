<?php

namespace App\Http\Requests\Expense;

use Illuminate\Foundation\Http\FormRequest;

class UpdateExpenseRequest extends FormRequest
{
    public function authorize(): bool
    {
        return in_array($this->user()->role->value, ['admin','treasurer']);
    }

    public function rules(): array 
    {
        return [
            'description' => ['sometimes','string','max:200'],
            'total_amount' => ['sometimes','numeric','min:1'],
        ];
    }

    public function messages(): array 
    {
        return [
            'total_amount.min' => 'Expense amount must be at least KES 1.',
        ];
    }
}