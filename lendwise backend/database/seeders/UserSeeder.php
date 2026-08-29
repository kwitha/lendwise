<?php

namespace Database\Seeders;

use App\Models\User;
use Illuminate\Database\Seeder;
use Illuminate\Support\Facades\Hash;

class UserSeeder extends Seeder
{
    public function run(): void
    {
        // ── Admin ────────────────────────────────────────────────
        User::create([
            'name'         => 'LendWise Admin',
            'email'        => 'admin@lendwise.com',
            'password'     => Hash::make('Admin@1234'),
            'role'         => 'admin',
            'phone'        => '0700000001',
            'mpesa_number' => '0700000001',
            'id_number'    => 'ADMIN001',
            'is_active'    => true,
        ]);

        // ── Loan Officers ────────────────────────────────────────
        $officers = [
            [
                'name'         => 'James Mwangi',
                'email'        => 'james.mwangi@lendwise.com',
                'phone'        => '0711000001',
                'mpesa_number' => '0711000001',
                'id_number'    => 'OFF001',
            ],
            [
                'name'         => 'Grace Wanjiku',
                'email'        => 'grace.wanjiku@lendwise.com',
                'phone'        => '0711000002',
                'mpesa_number' => '0711000002',
                'id_number'    => 'OFF002',
            ],
            [
                'name'         => 'Peter Otieno',
                'email'        => 'peter.otieno@lendwise.com',
                'phone'        => '0711000003',
                'mpesa_number' => '0711000003',
                'id_number'    => 'OFF003',
            ],
            [
                'name'         => 'Sarah Njeri',
                'email'        => 'sarah.njeri@lendwise.com',
                'phone'        => '0711000004',
                'mpesa_number' => '0711000004',
                'id_number'    => 'OFF004',
            ],
            [
                'name'         => 'David Kamau',
                'email'        => 'david.kamau@lendwise.com',
                'phone'        => '0711000005',
                'mpesa_number' => '0711000005',
                'id_number'    => 'OFF005',
            ],
        ];

        foreach ($officers as $officer) {
            User::create(array_merge($officer, [
                'password'  => Hash::make('Officer@1234'),
                'role'      => 'loan_officer',
                'is_active' => true,
            ]));
        }

        // ── Group 1 Leaders — Mathare Traders ───────────────────
        User::create([
            'name'         => 'Alice Wambui',
            'email'        => 'chair.matharetraders@lendwise.com',
            'password'     => Hash::make('Chair@1234'),
            'role'         => 'chairperson',
            'phone'        => '0722000001',
            'mpesa_number' => '0722000001',
            'id_number'    => 'MT001',
            'is_active'    => true,
        ]);

        User::create([
            'name'         => 'John Kariuki',
            'email'        => 'treasurer.matharetraders@lendwise.com',
            'password'     => Hash::make('Treasurer@1234'),
            'role'         => 'treasurer',
            'phone'        => '0722000002',
            'mpesa_number' => '0722000002',
            'id_number'    => 'MT002',
            'is_active'    => true,
        ]);

        User::create([
            'name'         => 'Mary Akinyi',
            'email'        => 'secretary.matharetraders@lendwise.com',
            'password'     => Hash::make('Secretary@1234'),
            'role'         => 'secretary',
            'phone'        => '0722000003',
            'mpesa_number' => '0722000003',
            'id_number'    => 'MT003',
            'is_active'    => true,
        ]);

        // ── Group 1 Members — Mathare Traders ───────────────────
        $group1Members = [
            [
                'name'         => 'Peter Njoroge',
                'email'        => 'peter.njoroge.matharetraders@lendwise.com',
                'phone'        => '0722000004',
                'mpesa_number' => '0722000004',
                'id_number'    => 'MT004',
            ],
            [
                'name'         => 'Jane Muthoni',
                'email'        => 'jane.muthoni.matharetraders@lendwise.com',
                'phone'        => '0722000005',
                'mpesa_number' => '0722000005',
                'id_number'    => 'MT005',
            ],
            [
                'name'         => 'Samuel Ochieng',
                'email'        => 'samuel.ochieng.matharetraders@lendwise.com',
                'phone'        => '0722000006',
                'mpesa_number' => '0722000006',
                'id_number'    => 'MT006',
            ],
        ];

        foreach ($group1Members as $member) {
            User::create(array_merge($member, [
                'password'  => Hash::make('Member@1234'),
                'role'      => 'member',
                'is_active' => true,
            ]));
        }

        // ── Group 2 Leaders — Kibera Business Group ──────────────
        User::create([
            'name'         => 'Ruth Chebet',
            'email'        => 'chair.kiberabusiness@lendwise.com',
            'password'     => Hash::make('Chair@1234'),
            'role'         => 'chairperson',
            'phone'        => '0733000001',
            'mpesa_number' => '0733000001',
            'id_number'    => 'KB001',
            'is_active'    => true,
        ]);

        User::create([
            'name'         => 'Daniel Mwenda',
            'email'        => 'treasurer.kiberabusiness@lendwise.com',
            'password'     => Hash::make('Treasurer@1234'),
            'role'         => 'treasurer',
            'phone'        => '0733000002',
            'mpesa_number' => '0733000002',
            'id_number'    => 'KB002',
            'is_active'    => true,
        ]);

        User::create([
            'name'         => 'Esther Wangari',
            'email'        => 'secretary.kiberabusiness@lendwise.com',
            'password'     => Hash::make('Secretary@1234'),
            'role'         => 'secretary',
            'phone'        => '0733000003',
            'mpesa_number' => '0733000003',
            'id_number'    => 'KB003',
            'is_active'    => true,
        ]);

        // ── Group 2 Members — Kibera Business Group ──────────────
        $group2Members = [
            [
                'name'         => 'Joseph Mutua',
                'email'        => 'joseph.mutua.kiberabusiness@lendwise.com',
                'phone'        => '0733000004',
                'mpesa_number' => '0733000004',
                'id_number'    => 'KB004',
            ],
            [
                'name'         => 'Caroline Nduta',
                'email'        => 'caroline.nduta.kiberabusiness@lendwise.com',
                'phone'        => '0733000005',
                'mpesa_number' => '0733000005',
                'id_number'    => 'KB005',
            ],
            [
                'name'         => 'Michael Omondi',
                'email'        => 'michael.omondi.kiberabusiness@lendwise.com',
                'phone'        => '0733000006',
                'mpesa_number' => '0733000006',
                'id_number'    => 'KB006',
            ],
        ];

        foreach ($group2Members as $member) {
            User::create(array_merge($member, [
                'password'  => Hash::make('Member@1234'),
                'role'      => 'member',
                'is_active' => true,
            ]));
        }
    }
}