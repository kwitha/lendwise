<?php

namespace App\Http\Middleware;

use Closure;
use Illuminate\Http\Request;
use Symfony\Component\HttpFoundation\Response;

class CheckTreasurerAccess
{
    public function handle(Request $request, Closure $next): Response
    {
        $user = $request->user();

        if (!in_array($user->role->value, [
            'admin',
            'loan_officer',
            'chairperson',
            'treasurer',
            'secretary',
        ])) {
            return response()->json([
                'message' => 'Access denied. '
                    . 'This page is only accessible to group leaders, '
                    . 'loan officers, and admin.',
            ], 403);
        }

        return $next($request);
    }
}