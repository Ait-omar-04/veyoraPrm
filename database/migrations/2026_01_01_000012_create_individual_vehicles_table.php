<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('individual_vehicles', function (Blueprint $table) {
            $table->foreignId('vehicle_id')->primary()->constrained('vehicles')->cascadeOnDelete();
            $table->foreignId('owner_id')->constrained('users')->cascadeOnDelete();
            $table->foreignId('localisation_id')->nullable()->constrained('localisations')->nullOnDelete();
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('individual_vehicles');
    }
};
