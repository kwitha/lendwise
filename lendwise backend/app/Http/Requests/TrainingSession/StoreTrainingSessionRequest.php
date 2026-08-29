<?php

namespace App\Http\Requests\TrainingSession;

use Illuminate\Foundation\Http\FormRequest;

class StoreTrainingSessionRequest extends FormRequest
{
    public function authorize():bool
    {
        return in_array($this->user()->role->value, ['admin','loan_officer']);
    }
    public function rules():array 
    {
        $groupId = $this->route('group');

        return [
            'day_number' => [
                'required',
                'interger',
                'in:1,2,3',

                function ($attribute,$value,$fail) use ($groupId) {
                    $exists = \App\Models\TrainingSession::where('group_id', $groupId)
                        ->where('day_number',$value)
                        ->exists();
                        if($exists) {
                            $fail("Day {$value} training has already been recorded for this group.");
                        }
                },
            ],

            'session_date' => [
                'required',
                'date',
                'before_or_equal:today',

                function ($attribute,$value,$fail) use ($groupId) {
                    $dayNumber = $this->input('day_number');
                    if ($dayNumber > 1) {
                        $previousDay =$dayNumber - 1;
                       $exists = \App\Models\TrainingSession::where('group_id', $groupId)
                           ->where('day_number', $previousDay)
                           ->exists();
                        if (!$exists) {
                            $fail("Day {$previousDay} training must be recorded before Day {$dayNumber}.");
                        }
                    }
                },
            ],
            'topics_covered' => ['nullable', 'string'],
            'notes' => ['nullable','string'],
            'leaders_elected' => ['required_if:day_number,3','boolean'],
            'meeting_day_set' => ['required_if:day_number,3','boolean'],
            'rules_explained' =>['required_if:day_number,3','boolean'],
            'products_explained' => ['required_if:day_number,3', 'boolean'],
        ];
    }

    public function message():array 
    {
        return [
            'day_number.required' => 'Training day number is required.',
            'day_number.in' => 'Training day must be 1,2, or 3.',
            'session_date.required' => 'Session date is required.',
            'session_date.before_or_equal' => 'Session date cannot be in the future.',
            'leaders_elected.required_if' => 'Please confirm whether leaders were elected on Day.',
            'meeting_day_set.required_if' => 'Please confirm whether the meeting day was set on Day 3.',
            'rules_explained.required_if' => 'Please confirm whether the rulesv were explained on Day 3.',
            'products_explained.required_if' => 'Please confirm whether loan products were explained on Day 3.',
        ];
    }
}