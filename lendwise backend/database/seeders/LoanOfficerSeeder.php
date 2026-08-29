<?php

namespace Database\Seeders;

use App\Models\LoanOfficer;
use App\Models\User;
use Illuminate\Database\Seeder;

class LoanOfficerSeeder extends Seeder
{
    public function run(): void
    {
        $officerEmails = [
            'james.mwangi@lendwise.com'  => 'LW-OFF-001',
            'grace.wanjiku@lendwise.com' => 'LW-OFF-002',
            'peter.otieno@lendwise.com'  => 'LW-OFF-003',
            'sarah.njeri@lendwise.com'   => 'LW-OFF-004',
            'david.kamau@lendwise.com'   => 'LW-OFF-005',
        ];

        foreach ($officerEmails as $email => $employeeNumber) {
            $user = User::where('email', $email)->first();
            LoanOfficer::create([
                'user_id'         => $user->id,
                'employee_number' => $employeeNumber,
                'hired_date'      => now()->subMonths(6)->toDateString(),
            ]);
        }
    }
}