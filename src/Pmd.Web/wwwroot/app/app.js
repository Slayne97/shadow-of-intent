// The AngularJS module. Everything else attaches to this object.
// 'ngRoute' gives us client-side routing: the URL after #! picks a template
// and a controller without the server being involved.
angular.module('pmd', ['ngRoute'])

    .config(['$routeProvider', function ($routeProvider) {
        $routeProvider
            .when('/dashboard', {
                templateUrl: '/app/views/dashboard.html',
                controller: 'DashboardController',
                controllerAs: 'vm'          // lets the template say vm.lines instead of $scope.lines
            })
            .when('/lines/:lineId', {
                templateUrl: '/app/views/line.html',
                controller: 'LineController',
                controllerAs: 'vm'
            })
            .when('/ehs', {
                templateUrl: '/app/views/ehs.html',
                controller: 'EhsController',
                controllerAs: 'vm'
            })
            .otherwise({ redirectTo: '/dashboard' });
    }])

    // A filter is a reusable formatter you can call from any template with |
    .filter('kwh', function () {
        return function (value) {
            return value === undefined || value === null ? '-' : Number(value).toFixed(4);
        };
    });
