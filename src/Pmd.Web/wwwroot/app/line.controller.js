angular.module('pmd').controller('LineController',
    ['api', '$routeParams', function (api, $routeParams) {

    var vm = this;

    vm.lineId = parseInt($routeParams.lineId, 10);   // comes from the #!/lines/:lineId route
    vm.line = null;
    vm.readings = [];
    vm.scrap = [];
    vm.loading = true;

    api.getLines()
        .then(function (lines) {
            vm.line = lines.filter(function (l) { return l.lineId === vm.lineId; })[0];
            return api.getReadings(vm.lineId, 8);
        })
        .then(function (readings) {
            vm.readings = readings;
            return api.getScrapBreakdown(vm.lineId);
        })
        .then(function (scrap) {
            vm.scrap = scrap;
            vm.loading = false;
        });

    // Bar width for the little CSS-only chart in the template.
    vm.barWidth = function (reading) {
        if (!vm.line || !vm.line.targetUnitsPerHour) { return 0; }
        return Math.min(100, Math.round(reading.unitsProduced * 100 / vm.line.targetUnitsPerHour));
    };

    vm.wasteBadge = function (wasteClass) {
        if (wasteClass === 'Hazardous')    { return 'text-bg-danger'; }
        if (wasteClass === 'NonHazardous') { return 'text-bg-secondary'; }
        return 'text-bg-success';
    };
}]);
