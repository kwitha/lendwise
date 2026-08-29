<?php

namespace App\Http\Controllers;

use App\Http\Controllers\Controller;
use App\Http\Requests\Auth\LoginRequest;
use App\Models\User;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Auth;
use Illuminate\Support\Facades\Hash;

class AuthController extends Controller
{
    public function login(LoginRequest $request): JsonResponse
    {
        if(!Auth::attempt($request->only('email','password'))){
            return response()->json([
                'message'=> 'Invalid email or password.',
            ],401);
        }
        $user = User::where('email',$request->email)->firstOrFail();

        if(!$user->is_active){
            Auth::logout();
            return response()->json([
                'message'=> 'Your account has been deactivated. Please contact LendWise.',
            ],403);
        }
        $patternCheck = $this->validateEmailMatchesRole($request->email,$user->role->value);
        if(!$patternCheck['valid']){
            Auth::logout();
            return response()->json([
                'message'=>$patternCheck['message'],
            ],403);
        }
        $user->tokens()->delete();

        $token = $user->createToken(
            name: 'lendwise-' . $user->role->value,
            abilities: $this->abilitiesForRole($user->role->value),
        )->plainTextToken;

        return response()->json([
            'message' => 'Login successful.',
            'token' => $token,
            'user' => [
                'id' => $user->id,
                'name' => $user->name,
                'email' => $user->email,
                'role' => $user->role,
                'phone' => $user->phone,
                'mpesa_number' => $user->mpesa_number,
                'is_active' => $user->is_active,
            ],
        ], 200);
    }

        public function me(Request $request): JsonResponse
        {
            $user = $request->user()->load($this->roleRelation($request->user()->role->value));

            return response()->json([
                'user' => $user,
            ],200);

        }

        public function logout(Request $request): JsonResponse
        {
            $request->user()->currentAccessToken()->delete();

            return response()->json([
                'message' => 'Logged out successfully.',
            ],200);
        }

        public function logoutAll(Request $request): JsonResponse
        {
            $request->user()->tokens()->delete();

            return response()->json([
                'message' => 'Logged out from all devices successfully.',
            ],200);
        }

        private function validateEmailMatchesRole(string $email, string $role): array
        {
            $domain = '@lendwise.com';
            $is_Lendwise = str_ends_with($email, $domain);
            $localPart = str_replace($domain, '', $email);

            return match($role){
                'admin' => $email === 'admin@lendwise.com'
                  ?['valid' => true]
                  :['valid' => false, 'message' => 'Admin must log in with admin@lendwise.com.'],

                  'loan_officer' => ($is_Lendwise && preg_match('/^[a-z]+\.[a-z]+$/', $localPart))
                     ?['valid' => true]
                     :['valid' => false, 'message' => 'Loan officer email must follow firstname.lastname@lendwise.com format.'],

                   'chairperson' => ($is_Lendwise && str_starts_with($localPart, 'chair.'))
                      ?['valid' => true]
                      :['valid' => false, 'message' => 'Chairperson email must follow chair.groupname@lendwise.com format.'],
                    'treasurer' => ($is_Lendwise && str_starts_with($localPart, 'treasurer.'))
                       ?['valid' => true]
                       :['valid' => false, 'message' => 'Treasurer email must follow treasurer.groupname@lendwise.com format.'],
                    'secretary' => ($is_Lendwise && str_starts_with($localPart, 'secretary.'))
                      ?['valid' => true]
                      :['valid' => false, 'message' => 'Secretary email must follow secretary.groupname@lendwise.com format.'],
                    'member' => ['valid' => true],
                    
                    default => ['valid' => false, 'message' =>'Unknown role.'],

            };
        }

        private function abilitiesForRole(string $role): array
        {
            return match ($role) {
                'admin' =>[
                    'admin:full-access',
                    'loans:disburse',
                    'groups:manage',
                    'officers:manage',
                    'reports:view',
                ],
                'loan_officer' => [
                    'groups:manage',
                    'members:manage',
                    'meetings:manage',
                    'loans:approve',
                    'savings:record',
                    'expenses:view',
                    'reports:record',
                ],
                'chairperson' => [
                    'loan:approve',
                    'meetings:view',
                    'savings:view',
                    'treasurer-page:view',
                    'expenses:view',
                ],
                'treasurer' =>[
                    'loans:approve',
                    'meetings:view',
                    'savings:record',
                    'expenses:record',
                    'treasurer-page:view',
                    'treasurer-page:edit',
                ],
                'secretary' =>[
                    'loans:approve',
                    'meetings:minutes',
                    'savings:view',
                    'treasurer-page:view',
                    'expenses:view',
                ],
                'member'=>[
                    'loans:apply',
                    'loans:approve',
                    'savings:view',
                    'group-page:view',
                ],

                default => [],
            };
        }
        private function roleRelation(string $role): array
        {
            return match ($role) {
                'loan_officer' => ['loanOfficer', 'loanOfficer.groups'],
                'chairperson',
                'treasurer',
                'secretary',
                'member' => ['groupMember', 'groupMember.group'],
                default => [],
            };
        
    
    }
}
