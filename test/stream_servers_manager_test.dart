import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:goplay/models/channel.dart';
import 'package:goplay/services/stream_decryptor.dart';

void main() {
  test('fetchChannelStreams decrypts multiple stream servers for Tier-1 channel manifest', () async {
    final categoryPayload = jsonEncode([
      {
        'name': 'Ekushey TV',
        'links': 'pro/ekushey.txt',
        'logo': 'https://fixture.example/ekushey.png',
      },
    ]);
    final manifestPayload = jsonEncode([
      {'name': 'Server 1: HD', 'link': 'https://stream.example/live.m3u8'},
      {'name': 'Server 2: SD', 'link': 'https://stream2.example/live.m3u8'},
    ]);

    final requestedUrls = <String>[];
    Future<({int statusCode, String body})> fixtureFetcher(
      String url,
      Map<String, String> headers,
    ) async {
      requestedUrls.add(url);
      if (url.endsWith('channels/Qk4xNzY3MDIzMTU1NzMy.txt')) {
        return (statusCode: 200, body: categoryPayload);
      }
      if (url.endsWith('pro/ekushey.txt')) {
        return (statusCode: 200, body: manifestPayload);
      }
      return (statusCode: 404, body: '');
    }

    final bangla = await StreamDecryptor.fetchCategoryChannels(
      endpoint: 'channels/Qk4xNzY3MDIzMTU1NzMy.txt',
      categoryId: 'bangla',
      customBaseUrl: 'https://fixture.example',
      httpFetcher: fixtureFetcher,
    );
    expect(bangla, isNotEmpty);
    final firstChannel = bangla.first;

    final servers = await StreamDecryptor.fetchChannelStreams(
      linksPath: firstChannel.streamUrl,
      channelId: firstChannel.id,
      channelName: firstChannel.name,
      category: firstChannel.category,
      customBaseUrl: 'https://fixture.example',
      httpFetcher: fixtureFetcher,
      forceRefresh: true,
    );

    expect(requestedUrls, hasLength(2));
    expect(servers, hasLength(2));
    for (int i = 0; i < servers.length; i++) {
      final s = servers[i];
      expect(s.id, 'playz_bangla_ekushey_tv_server_$i');
      expect(s.category, firstChannel.category);
      expect(s.streamUrl, isNotEmpty);
      expect(s.name, isNotEmpty);
    }
  });

  test('Server IDs do not contaminate category channels list', () {
    final channels = [
      Channel(
        id: 'playz_bangla_ekushey_tv',
        name: 'Ekushey Tv',
        category: 'Bangla',
        streamUrl: 'pro/test.txt',
      ),
      Channel(
        id: 'playz_bangla_ekushey_tv_server_0',
        name: 'Server 1: HD',
        category: 'Bangla',
        streamUrl: 'https://stream.example/live.m3u8',
      ),
      Channel(
        id: 'playz_bangla_ekushey_tv_server_1',
        name: 'Server 2: SD',
        category: 'Bangla',
        streamUrl: 'https://stream2.example/live.m3u8',
      ),
      Channel(
        id: 'playz_bangla_somoy_tv',
        name: 'Somoy TV',
        category: 'Bangla',
        streamUrl: 'pro/somoy.txt',
      ),
    ];

    final categoryChannels = channels
        .where((c) => c.category == 'Bangla' && !c.id.contains('_server_'))
        .toList();

    expect(categoryChannels.length, 2);
    expect(categoryChannels.map((c) => c.id).toList(), [
      'playz_bangla_ekushey_tv',
      'playz_bangla_somoy_tv',
    ]);
  });
}
