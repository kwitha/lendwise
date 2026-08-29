<?php

namespace App\Http\Requests\Meeting;

use Illuminate\Foundation\Http\FormRequest;

class StoreMeetingRequest extends FormRequest
{
    public function authorize():bool
    {
        return in_array($this->user()->role->value,['admin','loan_officer']);
    }

    public function rules(): array 
    {
        $groupId = $this->route('group');

        return [
            'meeting__date' => [
                'required',
                'date',

                function ($attribute, $value, $fail) {
                    $dayOfWeek = \Carbon\Carbon::parse($value)->dayOfWeek;
                    if (in_array($dayOfWeek,[0,6])) {
                        $fail('Meetings cannot be held on weekends.Please select a weekday(Monday to Friday).');
                    }
                },

                function ($attribute,$value,$fail) use ($groupId) {
                    $exists = \App\Models\Meeting::where('group_id', $groupId)
                         ->where('meeting_date', $value)
                         ->exists();
                    if ($exists) {
                        $fail('A meeting has already been recorded for this group on this date.');
                    }     
                },

                function ($attribute,$value,$fail) use ($groupId) {
                    $group = \App\Models\Group::find($groupId);
                    if ($group) {
                        $meetingDayName = strtolower(\Carbon\Carbon::parse($value)->englishDayOfWeek);
                        if ($meetingDayName !== $group->meeting_day->value) {
                            $fail("This group meets on" . ucfirst($group->meeting_day->value)
                                . "s only. The selected date fails on a "
                                . ucfirst($meetingDayName) . ".");
                        }
                    }
                },
            ],
        ];
    }

    public function messages(): array 
    {
        return [
            'meeting_date.required' => 'Meeting date is required.',
            'meeting_date.date' => 'Please  provide a valid date.',
        ];
    }
}