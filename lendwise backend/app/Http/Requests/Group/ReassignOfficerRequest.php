<?php

namespace App\Http\Requests\Group;

use Illuminate\Foundation\Http\FormRequest;

class ReassignOfficerRequest extends FormRequest
{
    public function authorize(): bool
    {
        return $this->user()->role->value === 'admin';
    }

    public function rules(): array 
    {
        return [
            'new_loan_officer_id' => [
                'required',
                'exists:loan_officers,id',
                function ($attribute,$value,$fail) {
                    $officer = \App\Models\LoanOfficer::with('user')->find($value);
                    if ($officer && !$officer->user->is_active){
                        $fail('Cannot reassign to an inactive loan officer.');
                    }
                },
            ],
            'reason' => ['required','string','max:500'],
        ];
    }

    public function messages(): array 
    {
        return [
            'new_loan_officer_id.required' => 'Please select a loan officer to reassign this group to.',
            'reason.required' => 'Please provide a reason for the reassignment.',
        ];
    }
}