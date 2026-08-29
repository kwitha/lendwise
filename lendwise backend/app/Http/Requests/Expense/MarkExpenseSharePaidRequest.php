<?php

namespace App\Http\Requests\Expense;

use Illuminate\Foundation\Http\FormRequest;

class MarkExpenseSharePaidRequest extends FormRequest
{
    public function authorize(): bool 
    {
        return in_array($this->user()->role->value, [
            'admin',
            'treasurer',
            'loan_officer',
        ]);
    }

    public function rules(): array 
    {
        return [];
    }
}