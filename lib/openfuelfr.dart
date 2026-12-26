import 'package:dio/dio.dart';
import 'package:openfuelfr/openfuelfr.dart';

import 'package:openfuelfr/src/service/get-gas-station-prices.service.dart';
import 'package:openfuelfr/src/utils/default_dio.dart';

export 'package:maps_toolkit/maps_toolkit.dart' show LatLng;

export 'src/constant/fuel_types.dart' show FuelType;
export 'src/exception/http.exception.dart' show HttpException;
export 'src/exception/no-station-found.exception.dart' show NoStationFoundException;
export 'src/model/fuel-price-statistics.model.dart' show FuelPriceStatistics;
export 'src/model/fuel-price.model.dart' show FuelPrice;
export 'src/model/gas-station-names.model.dart' show GasStationNames;
export 'src/model/gas-station.model.dart' show GasStation;
export 'src/model/open-day.model.dart' show OpenDay;
export 'src/model/opening-hours.model.dart' show OpeningHours;
export 'src/model/search-gas-station.model.dart' show SearchGasStation;
export 'src/service/get-gas-station-names.service.dart';
export 'src/service/price-statistics.service.dart' show PriceStatisticsService;
export 'src/service/search-gas-stations.service.dart' show SearchGasStationService;

class OpenFuelService {
  final Dio _dio;
  late final GetGasStationNamesService _getGasStationNamesService;
  late final GetGasStationPricesService _getGasStationPricesService;
  final SearchGasStationService _searchGasStationService = SearchGasStationService();
  final PriceStatisticsService _priceStatisticsService = PriceStatisticsService();

  /// The default client also trusts the root of the price feed's certificate,
  /// which Android lacks before version 15. A custom [dio] is used as is.
  OpenFuelService({Dio? dio}) : _dio = dio ?? createDefaultDio() {
    _getGasStationNamesService = GetGasStationNamesService(_dio);
    _getGasStationPricesService = GetGasStationPricesService(_getGasStationNamesService, _dio);
  }

  /// Fetches the instant feed, then indexes it for searching and averages it.
  Future<Map<int, GasStation>> getCurrentPrices() async {
    final Map<int, GasStation> gasStationPrices = await _getGasStationPricesService.getCurrentPrices();
    setGasStations(gasStationPrices);
    return gasStationPrices;
  }

  /// Downloads the instant feed without decoding it.
  ///
  /// Pair it with [parseInstantFeed] to cache the (small) zipped bytes and
  /// decode them off the main isolate.
  Future<List<int>> downloadInstantFeed() => _getGasStationPricesService.downloadInstantFeed();

  /// Downloads the station name list that the feed itself does not carry.
  Future<GasStationNames> downloadNames() => _getGasStationNamesService.getNames();

  /// Decodes a zipped instant feed. Pure, so it is safe to hand to
  /// `Isolate.run`.
  static Map<int, GasStation> parseInstantFeed(
    final List<int> zippedFeed, {
    final GasStationNames names = const GasStationNames.empty(),
  }) =>
      GetGasStationPricesService.parseInstantFeed(zippedFeed, names: names);

  /// Reuses an already fetched set of stations, e.g. one restored from cache.
  void setGasStations(final Map<int, GasStation> stations) {
    _searchGasStationService.setGasStations(stations);
    _priceStatisticsService.computeGlobalStatistics(stations);
  }

  GasStation findBestGasStation(
    final Map<int, GasStation> gasStationPrices,
    final SearchGasStation search,
  ) {
    setGasStations(gasStationPrices);
    return _searchGasStationService.findCheapestInRange(search);
  }

  /// Every station matching [search], cheapest first.
  List<GasStation> findGasStations(
    final Map<int, GasStation> gasStationPrices,
    final SearchGasStation search,
  ) {
    setGasStations(gasStationPrices);
    return _searchGasStationService.findInRange(search);
  }

  /// Distance in meters between [id] and the last searched position.
  double distanceTo(final int id) => _searchGasStationService.distance(id);

  FuelPriceStatistics getPriceStatistics() => _priceStatisticsService.globalStatistics;

  void close() => _dio.close();
}
