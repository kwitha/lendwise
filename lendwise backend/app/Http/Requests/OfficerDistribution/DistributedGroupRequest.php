<?php

namespace App\Http\Requests\OfficerDistribution;

use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Rule;

class DistributedGroupRequest extends FormRequest
{
    public function authorize():bool
    {
        return $this->user()->role->value === 'admin';
    }

    public function rules(): array
    {
        return [
            'from_loan_officer_id' => ['required', 'exists:loan_officers,id'],
            'type' => ['required', Rule::in(['temporary', 'permanent'])],
            'reason' => ['required', 'string', 'max:500'],
            'expires_at' => ['required_if:type,temporary', 'date', 'after:now'],
            'distribution' => ['required', 'array', 'min:1'],
            'distribution.*.group_id' => ['required', 'exists:groups,id'],
            'distribution.*.new_loan_officer_id' => ['required','exists:loan_officers,id',
                 function ($attribute,$value, $fail){
                    $officer = \App\Models\LoanOfficer::with('user')->find($value);
                    if ($officer && !$officer->user->is_active){
                        $fail('Cannot assign a group to an inactive loan officer.');
                    }
                 },
                 ],
        ];
    }

    public function messages(): array
    {
        return [
            'from_loan_officer_id.required' => 'Please specify which officer the groups are coming from.',
            'expires_at.required_if' =>'An expiry date is required for temporary distribution.',
            'distribution.required' => 'At least one group must be included  in the discribution.',
        ];
    }
}