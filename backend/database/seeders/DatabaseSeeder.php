<?php

namespace Database\Seeders;

use App\Models\Doctor;
use App\Models\User;
use Illuminate\Database\Seeder;

class DatabaseSeeder extends Seeder
{
    public function run(): void
    {
        if (! app()->environment('local', 'testing')) {
            return;
        }
        if ($password = config('demo.admin_password')) {
            User::firstOrCreate(['email' => 'admin@aafiatak.test'], [
                'name' => 'إدارة عافيتك', 'password' => $password, 'is_admin' => true,
            ]);
        }
        User::firstOrCreate(['phone' => '770000001'], ['name' => 'أحمد سالم']);
        User::firstOrCreate(['phone' => '770000002'], ['name' => 'سارة علي']);

        $services = [
            ['د. سارة عبدالله', 'طب الأسرة', 'استشارة طب الأسرة', 'فرع التحرير', 5000],
            ['د. سامي عادل', 'طب الأطفال', 'متابعة الأطفال', 'فرع حدة', 7000],
            ['د. منى صالح', 'الأمراض الجلدية', 'كشف جلدية', 'فرع التحرير', 9000],
        ];
        foreach ($services as [$name, $specialty, $service, $branch, $price]) {
            $doctor = Doctor::firstOrCreate(['name' => $name], ['specialty' => $specialty]);
            $offering = $doctor->offerings()->firstOrCreate(
                ['service' => $service, 'branch' => $branch],
                ['price_yer' => $price]
            );
            for ($day = 1; $day <= 7; $day++) {
                $offering->windows()->firstOrCreate([
                    'date' => today('Asia/Aden')->addDays($day)->toDateString(),
                ], [
                    'starts_at' => '10:00', 'ends_at' => '10:30',
                    'capacity' => $day === 1 ? 1 : 4,
                ]);
            }
        }
    }
}
