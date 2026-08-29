<?php

namespace App\Http\Requests\Loan;

use Illuminate\Foundation\Http\FormRequest;

class StoreLoanRequest extends FormRequest
{
    public function authorize():bool 
    {
         return in_array($this->user()->role->value, [
            'admin',
            'loan_officer',
            'chairperson',
            'treasurer',
            'secretary',
            'member',
         ]);
    }

    public function rules(): array 
    {
        return [
            'group_member_id' => [
                'required',
                'exists:group_member,id',
            ],
            'circle' => [
                'required',
                'integer',
                'in:1,2',
            ],
            'amount' => [
                'required',
                'numeric',

                function ($attribute, $value,$fail) {
                    $circle = $this->input('circle');
                    if ($circle == 1 && ($value < 2000 || $value > 5000)) {
                        $fail('Circle 1 loan amount must be between KES 2,000 and KES 5,000.');
                    }
                    if ($circle == 2 && ($value < 6000 || $value > 10000)) {
                        $fail('Circle 2 loan amount must be between KES 6,000 and KES 10,000.');
                    }
                    $circle1Amounts = [2000,3000,4000,5000];
                    $circle2Amounts = [6000,7000,8000,9000,10000];
                    $allowed = $circle == 1 ? $circle1Amounts : $circle2Amounts;
                    if (!in_array($value, $allowed)) {
                        $fail("Invalid loan amount. Allowed amounts for Circle {$circle}: KES "
                           . implode(',KES ',$allowed) . '.');
                    }
                },
            ],
            'duration_weeks' => [
                'required',
                'integer',

                function ($attribute,$value,$fail) {
                    $circle = $this->input('circle');
                    if ($circle == 1 && $value !== 4) {
                        $fail('Circle 1 loans must be repaid within 4 weeks.');
                    }
                    if ($circle == 2 && !in_array($value, [4,6])) {
                        $fail('Circle 2 loans must be repaid within 4 or 6 weeks.');
                    }
                },
            ],
        ];
    }

    public function messages(): array 
    {
        return [
            'group_member_id.required' => 'Please specify which member is applying.',
            'group_member_id.exists' => 'Member not found.',
            'circle.required' => 'Loan circle is required.',
            'circle.in' => 'Loan circle must be 1 or 2.',
            'amount.required' => 'Loan amount is required.',
            'duration_weeks.required' => 'Loan duration is required.',
        ];
    }
}