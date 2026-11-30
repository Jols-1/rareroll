import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import '../models/game_catalog.dart';

class CatalogRepository {
  CatalogRepository({http.Client? client, Uri? endpoint, this.timeout = const Duration(seconds: 5)})
      : _client = client ?? http.Client(), endpoint = endpoint ?? defaultEndpoint;
  final http.Client _client;
  final Uri endpoint;
  final Duration timeout;

  static Uri get defaultEndpoint {
    const configured = String.fromEnvironment('CATALOG_URL');
    if (configured.isNotEmpty) return Uri.parse(configured);
    final host = !kIsWeb && defaultTargetPlatform == TargetPlatform.android ? '10.0.2.2' : '127.0.0.1';
    return Uri.parse('http://$host:8090/catalog.php');
  }

  Future<GameCatalog> load() async {
    final response = await _client.get(endpoint, headers: {'Accept': 'application/json'}).timeout(timeout);
    if (response.statusCode == 404) throw const FormatException('No published catalog. Publish a draft in the local admin.');
    if (response.statusCode != 200) throw const FormatException('The local catalog server is unavailable.');
    if (!(response.headers['content-type'] ?? '').toLowerCase().contains('application/json') || response.bodyBytes.length > 2 * 1024 * 1024) throw const FormatException('The server did not return a valid JSON catalog.');
    final data = jsonDecode(utf8.decode(response.bodyBytes));
    if (data is! Map<String, dynamic>) throw const FormatException('Invalid catalog response.');
    return GameCatalog.fromJson(data, endpoint);
  }
  void close() => _client.close();
}
