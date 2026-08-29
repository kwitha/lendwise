<?php

namespace Database\Seeders;

use Illuminate\Database\Seeder;

class DatabaseSeeder extends Seeder
{
    public function run(): void
    {
        $this->call([
            UserSeeder::class,
            LoanOfficerSeeder::class,
            GroupSeeder::class,
            GroupMemberSeeder::class,
            TrainingSessionSeeder::class,
            MeetingSeeder::class,
            SavingSeeder::class,
            ExpenseSeeder::class,
            LoanSeeder::class,
        ]);
    }
}