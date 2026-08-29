<?php

namespace App\Http\Requests\GroupMember;

use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Rule;

class AssignLeaderRequest extends FormRequest
{
    public function authorize(): bool 
    {
        return in_array($this->user()->role->value, ['admin','loan_officer']);
    }

    public function rule(): array 
    {
        return [
            'group_role' => [
                'required',
                Rule::in(['chairperson','treasurer','secretary','member']),
            ],
        ];
    }

    public function message(): array 
    {
        return [
            'group_role.required' => 'Please specify the role to  assign.',
            'group_role.in' => 'Role must be chairperson,secretary, or member.',
        ];
    }
}