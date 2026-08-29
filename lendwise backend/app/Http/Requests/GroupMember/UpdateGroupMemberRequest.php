<?php

namespace App\Http\Requests\GroupMember;

use Illuminate\Foundation\Http\FormRequest;

class UpdateGroupMemberRequest extends FormRequest
{
    public function authorize(): bool 
    {
        return in_array($this->user()->role->value, ['admin','loan_officer']);
    }

    public function rules(): array 
    {
        $memberId = $this->route('member');
        $userId = \App\Models\GroupMember:: find($memberId)?->user_id;

        return [
            'name' =>['sometimes','string','max:255'],
            'phone' =>['sometimes','string','max:20'],
            'mpesa_number' =>['sometimes','string','max:20'],
            'id_number' => ['sometimes','string','max:50',"unique:users,id_number,{$userId}"],
            
            'business_name' => ['sometimes','string','max:150'],
            'business_permit_number' => ['nullable','string','max:100'],
            'business_description' => ['nullable','string'],
            'business_location' => ['nullable','string','max:255'],
            'estimated_business_capital' => ['nullable','numeric','min:0'],

            'home_address' => ['nullable','string'],
            'collateral_description' => ['nullable','string'],
            'collateral_photos' => ['nullable','array'],
            'collateral_photos.*' =>['file','image','max:2048'],
            
        ];
    }
}