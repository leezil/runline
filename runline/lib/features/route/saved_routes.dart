import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:kakao_map_sdk/kakao_map_sdk.dart' show LatLng;
import 'package:sembast/sembast.dart';

import '../route_recommendation/recommended_route.dart';
import '../running/history/running_history_repository.dart';

class SavedRoutes {
  SavedRoutes({this.openDatabase = RunningHistory.openLocalDatabase});

  static final instance = SavedRoutes();
  static final _store = intMapStoreFactory.store('saved_generated_routes_v1');
  final Future<Database> Function() openDatabase;
  final _changes = ValueNotifier(0);
  ValueListenable<int> get changes => _changes;

  /// Returns false when the same path is already saved.
  Future<bool> save(RecommendedRoute route, {String? title}) async {
    if (!route.canRun) throw ArgumentError('Only runnable routes can be saved');
    final name = _name(title ?? route.name);
    final database = await openDatabase();
    final geometry = jsonEncode([
      for (final point in route.coordinates) [point.longitude, point.latitude],
    ]);
    final added = await database.transaction((transaction) async {
      final existing = await _store.findFirst(
        transaction,
        finder: Finder(filter: Filter.equals('geometry', geometry)),
      );
      if (existing != null) return false;
      await _store.add(transaction, {
        'name': name,
        'distanceKm': route.distanceKm,
        'durationUs': route.estimatedDuration.inMicroseconds,
        'geometry': geometry,
      });
      return true;
    });
    if (added) _changes.value++;
    return added;
  }

  Future<RecommendedRoute> rename(RecommendedRoute route, String title) async {
    final name = _name(title);
    const prefix = 'saved-route-';
    final key = route.id.startsWith(prefix)
        ? int.tryParse(route.id.substring(prefix.length))
        : null;
    if (key == null) throw ArgumentError('A saved route is required');
    final database = await openDatabase();
    final updated = await _store.record(key).update(database, {'name': name});
    if (updated == null) throw StateError('Saved route no longer exists');
    _changes.value++;
    return _decode(key, updated);
  }

  String _name(String title) {
    final name = title.trim();
    if (name.isEmpty) throw ArgumentError('A title is required');
    return name;
  }

  Future<List<RecommendedRoute>> list() async {
    final rows = await _store.find(
      await openDatabase(),
      finder: Finder(sortOrders: [SortOrder(Field.key, false)]),
    );
    return [for (final row in rows) _decode(row.key, row.value)];
  }

  RecommendedRoute _decode(int key, Map<String, Object?> row) =>
      RecommendedRoute(
        id: 'saved-route-$key',
        name: row['name'] as String,
        distanceKm: (row['distanceKm'] as num).toDouble(),
        estimatedDuration: Duration(microseconds: row['durationUs'] as int),
        source: RouteDataSource.api,
        coordinates: [
          for (final point in jsonDecode(row['geometry'] as String) as List)
            LatLng((point[1] as num).toDouble(), (point[0] as num).toDouble()),
        ],
      );
}
