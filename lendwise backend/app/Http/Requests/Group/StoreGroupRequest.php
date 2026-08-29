<?php

namespace App\Http\Requests\Group;

use Illuminate\Foundation\Http\FormRequest;
use App\Enums\MeetingDay;
use Illuminate\Validation\Rules\Enum;

class StoreGroupRequest extends FormRequest
{
    public function authorize(): bool
    {
        return in_array($this->user()->role->value,['admin','loan_officer']);
    }

    public function rules(): array
    {
        return [
            'name' => ['required', 'string', 'max:100','unique:group,name'],
            'meeting_day' =>['required', new Enum(MeetingDay::class)],
            'meeting_time' =>['nullable','date_format:H:i'],
            'meeting_venue' =>['nullable', 'string','max:255'],
            'loan_officer_id' =>[
                'required_if:role,admin',
                'nullable',
                'exists:loan_officers,id',
                function ($attribute,$value,$fail) {
                    if($value){
                        $officer = \App\Models\LoanOfficer::with('user')->find($value);
                        if($officer && !$officer->user->is_active){
                            $fail('Cannot assign a group to an inactive loan officer.');
                        }
                    }
                },
            ],
            'formed_at' => ['nullable','date','before_or_equal:today'],
        ];
    }
    public function messages(): array
    {
        return [
            'name.required' => 'Group name is required.',
            'name.unique' =>'A group with this name already exists.',
            'meeting_day.required' =>'Meeting day is required.',
            'loan_officer_id.required_if' =>'Please assign a loan officer to this group.',
            'formed_at.before_or_equal' => 'Formation date cannot be in the future.',
        ];
    }
}