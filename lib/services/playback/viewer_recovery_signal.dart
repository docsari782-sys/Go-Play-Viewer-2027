import 'package:dio/dio.dart';
import '../../models/channel.dart';

/// Sends a bounded, channel-specific failure signal to the GoPlay backend.
/// The endpoint URL is injected at build time; recovery stays disabled when
/// no test/production backend has explicitly been configured.
class ViewerRecoverySignal {
  ViewerRecoverySignal({Dio? dio}) : _dio = dio ?? Dio();

  final Dio _dio;
  static const String _baseUrl = String.fromEnvironment(
    'GOPLAY_RECOVERY_API_BASE_URL',
    defaultValue: '',
  );

  static bool get isEnabled => _baseUrl.trim().isNotEmpty;

  Future<void> reportAllSourcesFailed(Channel failedChannel) async {
    final baseUrl = _baseUrl.trim().replaceFirst(RegExp(r'/+$'), '');
    if (baseUrl.isEmpty) return;

    final marker = failedChannel.id.lastIndexOf('_srv_');
    final channelId = marker > 0
        ? failedChannel.id.substring(0, marker)
        : failedChannel.id;
    final streamServerId = marker > 0
        ? failedChannel.id.substring(marker + 5)
        : null;

    if (channelId.isEmpty) return;
    try {
      await _dio.post<dynamic>(
        '$baseUrl/api/scraper/recovery/viewer-signal',
        data: {
          'channelId': channelId,
          if (streamServerId != null && streamServerId.isNotEmpty)
            'streamServerId': streamServerId,
          'errorClass': 'all_sources_failed',
        },
        options: Options(
          contentType: Headers.jsonContentType,
          sendTimeout: const Duration(seconds: 4),
          receiveTimeout: const Duration(seconds: 5),
          headers: const {'Cache-Control': 'no-store'},
        ),
      );
    } catch (_) {
      // Recovery signaling must never interrupt the player's failure UI.
    }
  }
}
