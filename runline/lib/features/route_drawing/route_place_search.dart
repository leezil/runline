import 'dart:convert';

import 'package:http/http.dart' as http;

import '../route_generation/route_api.dart';

typedef RoutePlace = ({
  String name,
  String address,
  double longitude,
  double latitude,
});
typedef RoutePlaceSearch = Future<List<RoutePlace>> Function(String query);

const _config = RouteApiConfig();
bool get canSearchRoutePlaces =>
    _config.hasToken && _config.baseUrl.trim().isNotEmpty;

Future<List<RoutePlace>> searchRoutePlaces(String query) async {
  final client = http.Client();
  try {
    return await lookupRoutePlaces(client, query, _config);
  } finally {
    client.close();
  }
}

Future<List<RoutePlace>> lookupRoutePlaces(
  http.Client client,
  String query,
  RouteApiConfig config,
) async {
  final term = query.trim();
  if (term.isEmpty) return [];
  final uri = config
      .endpoint('/v1/location-search')
      .replace(queryParameters: {'q': term});
  final response = await client
      .get(
        uri,
        headers: {
          'Authorization': 'Bearer ${config.token.trim()}',
          'ngrok-skip-browser-warning': '1',
        },
      )
      .timeout(const Duration(seconds: 15));
  if (response.statusCode != 200) {
    throw StateError('Place search failed (HTTP ${response.statusCode})');
  }
  final data =
      jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
  return [
    for (final row in data['items'] as List)
      (
        name: row['name'] as String,
        address: row['address'] as String,
        longitude: (row['longitude'] as num).toDouble(),
        latitude: (row['latitude'] as num).toDouble(),
      ),
  ];
}
