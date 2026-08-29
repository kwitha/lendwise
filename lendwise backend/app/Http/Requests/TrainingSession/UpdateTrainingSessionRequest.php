<?php

namespace App\Http\Requests\TrainingSession;

use Illuminate\Foundation\Http\FormRequest;

class UpdateTrainingSessionRequest extends FormRequest
{
    public function authorize(): bool
    {
        return in_array($this->user()->role->value, ['admin','loan_officer']);
    }

    public function rules():array 
    {
        return [
            'session_date' => ['sometimes','date','before_or_equal:today'],
            'topics_covered' => ['nullable','string'],
            'notes' =>['nullable','string'],
            'leaders_elected' =>['sometimes','boolean'],
            'meeting_day_set' =>['sometimes','boolean'],
            'rules_explained' =>['sometimes','boolean'],
            'products_explained' =>['sometimes','boolean'],
        ];
    }

    public function messages(): array 
    {
        return [
            'session_date.before_or_equal' => 'Session date cannot be in the future.',
        ];
    }
}