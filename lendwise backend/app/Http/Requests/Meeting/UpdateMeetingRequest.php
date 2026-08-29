<?php

namespace App\Http\Requests\Meeting;

use Illuminate\Foundation\Http\FormRequest;

class UpdateMeetingRequest extends FormRequest
{
    public function authorize():bool 
    {
        return in_array($this->user()->role->value,['admin','loan_officer']);
    }

    public function rules(): array 
    {
        return [
            'minutes' => ['sometimes', 'nullable','string'],
            'notes' => ['sometimes','nullable','string'],
        ];
    }
}
