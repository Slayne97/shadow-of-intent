angular.module('pmd').controller('EhsController', ['api', function (api) {

    var vm = this;

    vm.waste = [];
    vm.events = [];
    vm.loading = true;
    vm.denied = false;

    api.getWasteSummary()
        .then(function (waste) {
            vm.waste = waste;
            return api.getEhsEvents();
        })
        .then(function (events) {
            vm.events = events;
            vm.loading = false;
        })
        .catch(function (response) {
            // 403 = the [Authorize(Roles = ...)] attribute on EhsController said no.
            vm.denied = response.status === 403;
            vm.loading = false;
        });

    vm.wasteBadge = function (wasteClass) {
        if (wasteClass === 'Hazardous')    { return 'text-bg-danger'; }
        if (wasteClass === 'NonHazardous') { return 'text-bg-secondary'; }
        return 'text-bg-success';
    };

    vm.severityBadge = function (severity) {
        if (severity === 'High')   { return 'text-bg-danger'; }
        if (severity === 'Medium') { return 'text-bg-warning'; }
        return 'text-bg-light';
    };
}]);
