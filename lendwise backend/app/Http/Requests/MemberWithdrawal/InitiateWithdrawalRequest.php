<?php

namespace App\Http\Requests\MemberWithdrawal;

use Illuminate\Foundation\Http\FormRequest;

class InitiateWithdrawalRequest extends FormRequest

    {
        public function authorize(): bool 
        {
            return in_array($this->user()->role->value, [
                'admin',
                'loan_officer',
                'chairperson',
                'treasurer',
                'secretary',
            ]);
        }

        public function rules(): array 
        {
            return [
                'reason' => [
                    'required',
                    'string',
                    'min:10',
                    'max:1000',
                ],
            ];
        }

        public function messages(): array 
        {
            return [
                'reason.required'  => 'A reason for withdrawal is required.',
                'reason.min'       => 'Please provide a more  detailed reason (at least 10 characters).',
            ];
        }
    }
