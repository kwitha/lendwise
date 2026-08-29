<?php

namespace Database\Seeders;

use App\Models\Group;
use App\Models\GroupMember;
use App\Models\User;
use Illuminate\Database\Seeder;

class GroupMemberSeeder extends Seeder
{
    public function run(): void
    {
        $group1 = Group::where('name', 'Mathare Traders')->first();
        $group2 = Group::where('name', 'Kibera Business Group')->first();

        // ── Group 1 Members ──────────────────────────────────────
        $group1Data = [
            [
                'email'       => 'chair.matharetraders@lendwise.com',
                'group_role'  => 'chairperson',
                'business'    => 'Mathare Grocery Store',
                'capital'     => 50000,
                'savings'     => 1200,
                'circle'      => 1,
            ],
            [
                'email'       => 'treasurer.matharetraders@lendwise.com',
                'group_role'  => 'treasurer',
                'business'    => 'Kariuki Tailoring Shop',
                'capital'     => 30000,
                'savings'     => 900,
                'circle'      => 1,
            ],
            [
                'email'       => 'secretary.matharetraders@lendwise.com',
                'group_role'  => 'secretary',
                'business'    => 'Akinyi Salon',
                'capital'     => 25000,
                'savings'     => 800,
                'circle'      => 1,
            ],
            [
                'email'       => 'peter.njoroge.matharetraders@lendwise.com',
                'group_role'  => 'member',
                'business'    => 'Njoroge Hardware',
                'capital'     => 80000,
                'savings'     => 1500,
                'circle'      => 1,
            ],
            [
                'email'       => 'jane.muthoni.matharetraders@lendwise.com',
                'group_role'  => 'member',
                'business'    => 'Muthoni Cereals',
                'capital'     => 20000,
                'savings'     => 600,
                'circle'      => 1,
            ],
            [
                'email'       => 'samuel.ochieng.matharetraders@lendwise.com',
                'group_role'  => 'member',
                'business'    => 'Ochieng Electronics',
                'capital'     => 60000,
                'savings'     => 700,
                'circle'      => 1,
            ],
        ];

        foreach ($group1Data as $data) {
            $user = User::where('email', $data['email'])->first();
            GroupMember::create([
                'group_id'                   => $group1->id,
                'user_id'                    => $user->id,
                'group_role'                 => $data['group_role'],
                'business_name'              => $data['business'],
                'business_permit_number'     => 'BP-' . strtoupper(substr($data['business'], 0, 3)) . '-2024',
                'business_description'       => "Running {$data['business']} in Mathare area.",
                'business_location'          => 'Mathare, Nairobi',
                'estimated_business_capital' => $data['capital'],
                'home_address'               => 'Mathare North, Nairobi',
                'collateral_description'     => 'Business stock and household items',
                'registration_fee_paid'      => true,
                'registration_fee_paid_at'   => now()->subMonths(3)->toDateString(),
                'registration_fee_amount'    => 500.00,
                'total_savings'              => $data['savings'],
                'current_circle'             => $data['circle'],
                'circle2_first_application_done' => false,
                'status'                     => 'active',
                'joined_at'                  => now()->subMonths(3)->toDateString(),
            ]);
        }

        // ── Group 2 Members ──────────────────────────────────────
        $group2Data = [
            [
                'email'      => 'chair.kiberabusiness@lendwise.com',
                'group_role' => 'chairperson',
                'business'   => 'Chebet Boutique',
                'capital'    => 45000,
                'savings'    => 800,
            ],
            [
                'email'      => 'treasurer.kiberabusiness@lendwise.com',
                'group_role' => 'treasurer',
                'business'   => 'Mwenda Butchery',
                'capital'    => 35000,
                'savings'    => 700,
            ],
            [
                'email'      => 'secretary.kiberabusiness@lendwise.com',
                'group_role' => 'secretary',
                'business'   => 'Wangari Stationery',
                'capital'    => 20000,
                'savings'    => 600,
            ],
            [
                'email'      => 'joseph.mutua.kiberabusiness@lendwise.com',
                'group_role' => 'member',
                'business'   => 'Mutua Cyber Cafe',
                'capital'    => 55000,
                'savings'    => 900,
            ],
            [
                'email'      => 'caroline.nduta.kiberabusiness@lendwise.com',
                'group_role' => 'member',
                'business'   => 'Nduta Vegetable Stall',
                'capital'    => 15000,
                'savings'    => 550,
            ],
            [
                'email'      => 'michael.omondi.kiberabusiness@lendwise.com',
                'group_role' => 'member',
                'business'   => 'Omondi Mama Mboga',
                'capital'    => 18000,
                'savings'    => 620,
            ],
        ];

        foreach ($group2Data as $data) {
            $user = User::where('email', $data['email'])->first();
            GroupMember::create([
                'group_id'                   => $group2->id,
                'user_id'                    => $user->id,
                'group_role'                 => $data['group_role'],
                'business_name'              => $data['business'],
                'business_permit_number'     => 'BP-' . strtoupper(substr($data['business'], 0, 3)) . '-2024',
                'business_description'       => "Running {$data['business']} in Kibera area.",
                'business_location'          => 'Kibera, Nairobi',
                'estimated_business_capital' => $data['capital'],
                'home_address'               => 'Kibera, Nairobi',
                'collateral_description'     => 'Business stock and household items',
                'registration_fee_paid'      => true,
                'registration_fee_paid_at'   => now()->subMonths(2)->toDateString(),
                'registration_fee_amount'    => 500.00,
                'total_savings'              => $data['savings'],
                'current_circle'             => 1,
                'circle2_first_application_done' => false,
                'status'                     => 'active',
                'joined_at'                  => now()->subMonths(2)->toDateString(),
            ]);
        }
    }
}