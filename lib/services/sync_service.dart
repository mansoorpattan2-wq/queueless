import 'package:connectivity_plus/connectivity_plus.dart';

import 'api_service.dart';
import 'request_repository.dart';
import '../core/database/app_database.dart';

class SyncService {
  SyncService(
    this.repository,
    this.api,
    this.connectivity, {
    Future<bool> Function()? networkAvailable,
    this._onAccepted,
  }) : _networkAvailableOverride = networkAvailable;
  final RequestRepository repository;
  final ApiService api;
  final Connectivity connectivity;
  final Future<bool> Function()? _networkAvailableOverride;
  final Future<void> Function(String requestId, String queueToken)? _onAccepted;
  Future<void>? _running;
  final Map<String, Future<void>> _inFlightRequests = {};

  Future<void> syncAll() =>
      _running ??= _run().whenComplete(() => _running = null);

  Future<void> syncOne(String id) async {
    final request = await repository.getById(id);
    if (request == null || request.syncStatus == 'synced') return;
    await _syncRequest(request);
  }

  Future<void> _run() async {
    if (!await _hasNetwork() || !await api.isReachable()) return;
    for (final request in await repository.getPending()) {
      await _syncRequest(request);
    }
  }

  Future<bool> _hasNetwork() async {
    final override = _networkAvailableOverride;
    if (override != null) return override();
    final networks = await connectivity.checkConnectivity();
    return networks.any((result) => result != ConnectivityResult.none);
  }

  Future<void> _syncRequest(QueueRequest request) async {
    final inFlight = _inFlightRequests[request.id];
    if (inFlight != null) {
      await inFlight;
      return;
    }

    final operation = _performSync(request);
    _inFlightRequests[request.id] = operation;
    try {
      await operation;
    } finally {
      if (identical(_inFlightRequests[request.id], operation)) {
        _inFlightRequests.remove(request.id);
      }
    }
  }

  Future<void> _performSync(QueueRequest request) async {
    if (!await _hasNetwork() || !await api.isReachable()) {
      if (request.syncStatus == 'syncing') {
        await repository.setStatus(request.id, 'pending');
      }
      return;
    }
    await repository.setStatus(request.id, 'syncing');
    try {
      final data = await api.submit(request);
      final token = data['queue_token'];
      final version = data['server_version'];
      final accepted = data['accepted_at'];
      if (data['status'] != 'accepted' ||
          token is! String ||
          token.isEmpty ||
          version is! num ||
          accepted is! String) {
        throw const FormatException(
          'Server response is missing acceptance fields',
        );
      }
      await repository.saveAccepted(
        request.id,
        token: token,
        version: version.toInt(),
        acceptedAt: DateTime.parse(accepted),
      );
      await _onAccepted?.call(request.id, token);
    } on ApiException catch (error) {
      if (error.type == ApiErrorType.conflict) {
        await repository.setStatus(
          request.id,
          'conflict',
          error: error.message,
        );
      } else {
        await repository.setStatus(request.id, 'failed', error: error.message);
      }
    } on Object catch (error) {
      await repository.setStatus(request.id, 'failed', error: error.toString());
    }
  }
}
