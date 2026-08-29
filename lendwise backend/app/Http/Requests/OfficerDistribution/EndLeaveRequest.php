<?php

namespace App\Http\Requests\OfficerDistribution;

use Illuminate\Foundation\Http\FormRequest;

class EndLeaveRequest extends FormRequest
{
    public function authorize(): bool
    {
        return $this->user()->role->value === 'admin';
    }

    public function rules(): array
    {
        return [
            'leave_batch_id' => ['required', 'uuid','exists:group_officer_access,leave_batch_id']
        ];
    }
}