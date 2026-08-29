<?php

return [
    'paths' => ['api/*', 'sanctum/csrf-cookie'],

    'allowed_methods' => ['*'],

    'allowed_origins' => [
        'http://localhost:3000',   // Vue dev server
        'http://localhost:5173',   // Vite dev server
        'http://localhost:8080',   // Alternative Vue port
        'http://127.0.0.1:8000',  // Laravel dev server
        // Add production domain when deploying
        // 'https://app.lendwise.com',
    ],

    // Flutter uses http requests directly — allow all origins
    // for mobile. Restrict this in production.
    'allowed_origins_patterns' => ['*'],

    'allowed_headers' => ['*'],

    'exposed_headers' => [],

    'max_age' => 0,

    'supports_credentials' => true,
];