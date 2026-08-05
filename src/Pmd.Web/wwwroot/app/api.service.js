// The single place that knows the URLs of the backend.
// A controller never calls $http directly -- same rule as "only services touch
// the database" on the C# side, one layer up.
angular.module('pmd').factory('api', ['$http', function ($http) {

    function get(url) {
        return $http.get(url).then(function (response) { return response.data; });
    }

    return {
        getLines:          function ()               { return get('/api/lines'); },
        getReadings:       function (lineId, topN)   { return get('/api/lines/' + lineId + '/readings?topN=' + (topN || 8)); },
        getScrapBreakdown: function (lineId)         { return get('/api/lines/' + lineId + '/scrap'); },
        getAlerts:         function ()               { return get('/api/alerts'); },
        getWasteStreams:   function ()               { return get('/api/scrap/waste-streams'); },
        getWasteSummary:   function ()               { return get('/api/ehs/waste'); },
        getEhsEvents:      function ()               { return get('/api/ehs/events'); },

        logScrap: function (payload) {
            return $http.post('/api/scrap', payload).then(function (response) { return response.data; });
        }
    };
}]);
