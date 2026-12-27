<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('doctors', function (Blueprint $table) {
            $table->id();
            $table->string('name');
            $table->string('specialty');
            $table->timestamps();
        });
        Schema::create('offerings', function (Blueprint $table) {
            $table->id();
            $table->foreignId('doctor_id')->constrained();
            $table->string('service');
            $table->string('branch');
            $table->unsignedInteger('price_yer');
            $table->timestamps();
            $table->unique(['doctor_id', 'service', 'branch']);
        });
        Schema::create('arrival_windows', function (Blueprint $table) {
            $table->id();
            $table->foreignId('offering_id')->constrained();
            $table->date('date');
            $table->time('starts_at');
            $table->time('ends_at');
            $table->unsignedSmallInteger('capacity');
            $table->boolean('published')->default(true);
            $table->timestamps();
            $table->unique(['offering_id', 'date']);
        });
        Schema::create('appointments', function (Blueprint $table) {
            $table->id();
            $table->foreignId('user_id')->constrained();
            $table->foreignId('arrival_window_id')->constrained();
            $table->unsignedInteger('price_yer');
            $table->string('payment_mode')->default('PAY_AT_FACILITY');
            $table->uuid('request_id');
            $table->timestamp('cancelled_at')->nullable();
            $table->timestamps();
            $table->unique(['user_id', 'request_id']);
            $table->index(['arrival_window_id', 'cancelled_at']);
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('appointments');
        Schema::dropIfExists('arrival_windows');
        Schema::dropIfExists('offerings');
        Schema::dropIfExists('doctors');
    }
};
