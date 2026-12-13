<?php

return [
    'jwt_secret' => env('JWT_SECRET'),
    'jwt_days' => 7,
    'webhook_secret' => env('WEBHOOK_SECRET'),
    'min_basket' => 150.00,       // BR-02
    'free_delivery_from' => 400.00, // BR-03
    'delivery_fee' => 29.90,
];
