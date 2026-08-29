<?php

namespace App\Http\Requests\GroupMember;

use Illuminate\Foundation\Http\FormRequest;

class StoreGroupMemberRequest extends FormRequest
{
    public function authorize(): bool
    {
        return in_array($this->user()->role->value, ['admin','loan_officer']);
    }

    public function rules(): array 
    {
        return [
            'name' => ['required', 'string', 'max:255'],
            'email' => ['required', 'email','unique:users,email'],
            'password' => ['required','string','min:8','confirmed'],
            'phone' => ['required','string','max:20'],
            'mpesa_number' => ['required','string','max:20'],
            'id_number' => ['required','string','max:50','unique:users,id_number'],

            'business_name' => ['required','string','max:150'],
            'business_permit_number' =>['nullable','string','max:100'],
            'business_description' =>['nullable','string',],
            'business_location' => ['nullable','string','max:255'],
            'estimated_business_capital' =>['nullabel','numeric','min:0'],

            'home_address' => ['nullable','string'],
            'collateral_description' => ['nullable','string'],
            'collateral_photos' =>['nullable','array'],
            'collateral_photos.*' =>['file','image','max:2048'],

            'registration_fee_paid' => ['required','boolean'],
            'registration_fee_paid_at' => ['required_if:registration_fee_paid,true','nullable','date'],
        ];
    }

    public function message():array 
    {
        return [
            'name.required' => 'Member name is required.',
            'email.required' => 'Email address is required.',
            'email.unique' => 'This email is already registred.',
            'password.confirmed' => 'Password do not match.',
            'password.min' => 'Password must be at least 8 characters.',
            'phone.required' => 'Phone number is required.',
            'mpesa_number.required' => 'M-Pesa number  is required for loan disbursement.',
            'id_number.required' => 'National ID or Passport number is required.',
            'id_number.unique' => 'This ID number is already registered.',
            'business_name.required' => 'Business name is required.',
            'registration_fee_paid.required' => 'Please confirm if the registration fee has been paid.',
            'registration_fee_paid_at.required_if' => 'Please provide the date the registration fee was paid.',
        ];
    }
}