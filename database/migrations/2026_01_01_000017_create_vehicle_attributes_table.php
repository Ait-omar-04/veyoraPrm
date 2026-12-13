<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('vehicle_attributes', function (Blueprint $table) {
            $table->id();
            $table->foreignId('category_id')->constrained('vehicle_categories')->cascadeOnDelete();
            $table->string('name');
            $table->string('unit')->nullable();
            $table->string('value_type')->default('string');
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('vehicle_attributes');
    }
};
