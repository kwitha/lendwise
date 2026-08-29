<?php

namespace App\Http\Requests\Meeting;

use Illuminate\Foundation\Http\FormRequest;

class CloseMeetingRequest extends FormRequest
{
    public function authorize(): bool 
    {
        return in_array($this->user()->role->value,['admin','loan_officer']);
    }

    public function rules(): array 
    {
        return [
            'minutes' => ['required', 'string','min:10'],
        ];
    }

    public function messages(): array 
    {
        return [
            'minutes.required' => 'Meeting minutes are required to close a meeting.',
            'minutes.min' => 'Minutes must be at least 10 characters.',
        ];
    }
}