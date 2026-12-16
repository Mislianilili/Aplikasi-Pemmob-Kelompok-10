<?php

use CodeIgniter\Router\RouteCollection;

/** @var RouteCollection $routes */
$routes->get('/', 'Home::index');
$routes->group('api', ['namespace' => 'App\Controllers\Api'], function ($routes) {
    // Public Auth
    $routes->post('register', 'AuthController::register');
    $routes->post('login', 'AuthController::login');
    $routes->post('profile/update', 'AuthController::updateProfile');
    // Protected Routes (Wajib Bearer Token)
    $routes->group('', ['filter' => 'auth_token'], function ($routes) {
        $routes->get('user', 'AuthController::user');
        $routes->post('logout', 'AuthController::logout');

        $routes->get('dashboard', 'DashboardController::index');

        $routes->get('categories', 'CategoryController::index');
        $routes->post('categories', 'CategoryController::create');
        $routes->delete('categories/(:num)', 'CategoryController::delete/$1');

        $routes->get('transactions', 'TransactionController::index');
        $routes->post('transactions', 'TransactionController::create');
        $routes->put('transactions/(:num)', 'TransactionController::update/$1');
        $routes->delete('transactions/(:num)', 'TransactionController::delete/$1');

        $routes->get('budgets', 'BudgetController::index');
        $routes->post('budgets', 'BudgetController::create');
        $routes->delete('budgets/(:num)', 'BudgetController::delete/$1');
    });
});