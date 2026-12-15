import 'package:dio/dio.dart';

import '../../models/channel.dart';
import '../../models/event.dart';
import '../iptv/iptv_source_engine.dart';
import '../stream_decryptor.dart' as stream_decryptor;

/// Seam isolating external encrypted stream decryption and IPTV portal resolution.
abstract class StreamResolver {
  List<Channel>? getCachedChannelStreams(Channel channel);

  Future<List<Channel>> resolveEncryptedChannel(Channel channel);

  List<Channel>? getCachedEventStreams(SportEvent event);

  Future<List<Channel>> resolveSportEvent(
    SportEvent event, {
    bool forceRefresh = false,
  });

  Future<Channel> resolveIptvChannel(Channel channel);
}

/// Default production adapter backed by [StreamDecryptor] and an injected
/// [IptvSourceEngine].
class DefaultStreamResolver implements StreamResolver {
  const DefaultStreamResolver({IptvSourceEngine? iptvSourceEngine})
      : _iptvSourceEngine = iptvSourceEngine;

  final IptvSourceEngine? _iptvSourceEngine;

  @override
  List<Channel>? getCachedChannelStreams(Channel channel) {
    final url = channel.streamUrl.trim();
    if (url.isEmpty) return null;
    return stream_decryptor.StreamDecryptor.getCachedStreams(url, channel.id);
  }

  @override
  Future<List<Channel>> resolveEncryptedChannel(Channel channel) {
    return stream_decryptor.StreamDecryptor.fetchChannelStreams(
      linksPath: channel.streamUrl,
      channelId: channel.id,
      channelName: channel.name,
      category: channel.category,
      logo: channel.logo,
    );
  }

  List<Channel>? _resolveInlineStreams(SportEvent event) {
    if (event.inlineStreams.isEmpty) return null;
    return stream_decryptor.StreamDecryptor.channelsFromRawStreams(
      event.inlineStreams,
      eventId: event.id,
      logo: event.banner,
    );
  }

  @override
  List<Channel>? getCachedEventStreams(SportEvent event) {
    final inline = _resolveInlineStreams(event);
    if (inline != null) return inline;
    final linksPath = event.links;
    if (linksPath == null ||
        linksPath.isEmpty ||
        linksPath.startsWith('inline://')) {
      return null;
    }
    return stream_decryptor.StreamDecryptor.getCachedStreams(linksPath, event.id);
  }

  Future<List<Channel>> _resolveRapidApiFootballEvent(SportEvent event) async {
    final matchId = event.links!.substring('rapidapi://football/'.length).trim();
    if (matchId.isEmpty || !RegExp(r'^[a-zA-Z0-9_-]{1,100} = _resolveInlineStreams(event);
    if (inline != null) return inline;
    final linksPath = event.links;
    if (linksPath == null ||
        linksPath.isEmpty ||
        linksPath.startsWith('inline://')) {
      return const <Channel>[];
    }
    return stream_decryptor.StreamDecryptor.fetchAndDecryptStreams(
      linksPath: linksPath,
      eventId: event.id,
      eventTitle: '${event.homeTeam.name} vs ${event.awayTeam.name}',
      logo: event.banner,
      forceRefresh: forceRefresh,
    );
  }

  @override
  Future<Channel> resolveIptvChannel(Channel channel) async {
    final engine = _iptvSourceEngine ?? IptvSourceEngine();
    return engine.resolveChannelForPlayback(channel);
  }
}
).hasMatch(matchId)) {
      return const <Channel>[];
    }

    final response = await Dio().get<Map<String, dynamic>>(
      'https://goplay-backend-2027.vercel.app/api/football/stream/${Uri.encodeComponent(matchId)}',
      options: Options(
        responseType: ResponseType.json,
        receiveTimeout: const Duration(seconds: 15),
        sendTimeout: const Duration(seconds: 10),
      ),
    );
    final data = response.data;
    if (data == null || data['ok'] != true) return const <Channel>[];

    final rawStreams = data['streams'] is List
        ? List<dynamic>.from(data['streams'] as List)
        : <dynamic>[
            if (data['streamUrl'] is String) {'url': data['streamUrl']},
          ];

    final normalized = <Map<String, dynamic>>[];
    for (final item in rawStreams) {
      if (item is! Map) continue;
      final rawUrl = (item['url'] as String? ?? item['stream_url'] as String? ?? '').trim();
      if (rawUrl.isEmpty) continue;
      final parsed = Uri.tryParse(rawUrl);
      final actualUrl = parsed?.queryParameters['url'] ?? rawUrl;
      if (!actualUrl.startsWith('https://') && !actualUrl.startsWith('http://')) continue;
      normalized.add({
        'stream_url': actualUrl,
        'name': 'Football Stream ${normalized.length + 1}',
      });
    }

    return stream_decryptor.StreamDecryptor.channelsFromRawStreams(
      normalized,
      eventId: 'live_${event.id}',
      logo: event.banner,
    );
  }

  @override
  Future<List<Channel>> resolveSportEvent(
    SportEvent event, {
    bool forceRefresh = false,
  }) async {
    final eventLinks = event.links;
    if (eventLinks != null && eventLinks.startsWith('rapidapi://football/')) {
      return _resolveRapidApiFootballEvent(event);
    }

    final inline = _resolveInlineStreams(event);
    if (inline != null) return inline;
    final linksPath = event.links;
    if (linksPath == null ||
        linksPath.isEmpty ||
        linksPath.startsWith('inline://')) {
      return const <Channel>[];
    }
    return stream_decryptor.StreamDecryptor.fetchAndDecryptStreams(
      linksPath: linksPath,
      eventId: event.id,
      eventTitle: '${event.homeTeam.name} vs ${event.awayTeam.name}',
      logo: event.banner,
      forceRefresh: forceRefresh,
    );
  }

  @override
  Future<Channel> resolveIptvChannel(Channel channel) async {
    final engine = _iptvSourceEngine ?? IptvSourceEngine();
    return engine.resolveChannelForPlayback(channel);
  }
}
