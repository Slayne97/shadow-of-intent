angular.module('pmd').controller('DashboardController',
    ['api', '$timeout', function (api, $timeout) {

    var vm = this;

    vm.lines = [];
    vm.alerts = [];
    vm.loading = true;
    vm.error = null;

    // --- scrap form state ---------------------------------------------------
    vm.wasteStreams = [];
    vm.form = { lineId: null, wasteStreamId: null, quantity: null, reasonCode: '' };
    vm.formError = null;
    vm.saving = false;

    load();

    function load() {
        vm.loading = true;
        api.getLines()
            .then(function (lines) {
                vm.lines = lines;
                return api.getAlerts();
            })
            .then(function (alerts) {
                vm.alerts = alerts;
                return api.getWasteStreams();
            })
            .then(function (streams) {
                vm.wasteStreams = streams;
                vm.loading = false;
                // $timeout waits until AngularJS has rendered the rows, then lets
                // jQuery decorate the finished DOM. See highlightBreaches().
                $timeout(highlightBreaches);
            })
            .catch(function () {
                vm.error = 'Could not load production data.';
                vm.loading = false;
            });
    }

    vm.scrapPercent = function (line) {
        return 100 - line.yieldPercent;
    };

    vm.openScrapForm = function (line) {
        vm.formError = null;
        vm.form = {
            lineId: line.lineId,
            wasteStreamId: vm.wasteStreams.length ? vm.wasteStreams[0].wasteStreamId : null,
            quantity: null,
            reasonCode: ''
        };
        // Bootstrap 5 has no jQuery plugin API any more, so the modal is opened
        // through its own JS class.
        bootstrap.Modal.getOrCreateInstance(document.getElementById('scrapModal')).show();
    };

    vm.submitScrap = function () {
        vm.saving = true;
        vm.formError = null;

        api.logScrap(vm.form)
            .then(function () {
                bootstrap.Modal.getOrCreateInstance(document.getElementById('scrapModal')).hide();
                vm.saving = false;
                load();   // refresh: yield, alerts and the CSV all change
            })
            .catch(function (response) {
                // The message comes from a THROW inside usp_LogScrap.
                vm.formError = (response.data && response.data.error) || 'Could not save the scrap event.';
                vm.saving = false;
            });
    };

    // --- jQuery ---------------------------------------------------------------
    // AngularJS owns the data and the markup; jQuery is used for what it is
    // actually good at: reaching into rendered DOM for a visual effect.
    function highlightBreaches() {
        $('#lineTable tbody tr').each(function () {
            var $row = $(this);
            if ($row.data('breach') === true) {
                $row.addClass('table-danger').hide().fadeIn(600);
            }
        });
    }

    // Classic jQuery live filter over the rendered table.
    $(document).off('keyup.pmd').on('keyup.pmd', '#lineFilter', function () {
        var term = $(this).val().toLowerCase();
        $('#lineTable tbody tr').each(function () {
            $(this).toggle($(this).text().toLowerCase().indexOf(term) > -1);
        });
    });
}]);
