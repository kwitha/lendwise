<?php

namespace App\Http\Requests\Group;

use Illuminate\Foundation\Http\FormRequest;
use App\Enums\MeetingDay;
use Illuminate\Validation\Rules\Enum;

class UpdateGroupRequest extends FormRequest
{
    
        public function authorize():bool
        {
            return in_array($this->user()->role->value,['admin','loan_officer']);
        }

        public function rules(): array
        {
            $groupId = $this->route('group');

            return [
                'name' => ['sometimes','string','max:100',"unique:groups,name,{$groupId}"],
                'meeting_day' =>['sometimes', new Enum(MeetingDay::class)],
                'meeting_time' =>['nullable', 'date_format:H:i'],
                'meeting_venue' =>['nullable','string','max:255'],
            ];
        }

        public function messages(): array
        {
            return [
                'name.unique' =>'A group with this name already exists.',
                'meeting_day' =>'Invalid meeting day selected.',
            ];
        }
    }
