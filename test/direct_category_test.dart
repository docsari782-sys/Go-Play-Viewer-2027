import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:goplay/services/stream_decryptor.dart';

const testDirectCategoryEndpoints = {
  'bangla': 'channels/Qk4xNzY3MDIzMTU1NzMy.txt',
  'kolkata': 'channels/S29sa2F0YTE3NjcwMDgwNjY5MDg.txt',
  'kids': 'channels/S2lkczE3NjcwMDgyMjAzNzM.txt',
};

void main() {
  test('Fetch and decrypt all direct category channels from fixture feeds', () async {
    final requestedUrls = <String>[];
    Future<({int statusCode, String body})> fixtureFetcher(
      String url,
      Map<String, String> headers,
    ) async {
      requestedUrls.add(url);
      final matchingCategories = testDirectCategoryEndpoints.entries
          .where((entry) => url.endsWith(entry.value))
          .map((entry) => entry.key)
          .toList();
      if (matchingCategories.isEmpty) {
        return (statusCode: 404, body: '');
      }
      final category = matchingCategories.first;

      return (
        statusCode: 200,
        body: jsonEncode([
          {
            'name': '${category.toUpperCase()} Test Channel',
            'links': 'pro/${category}_test.txt',
            'visible': true,
          },
        ]),
      );
    }

    for (final entry in testDirectCategoryEndpoints.entries) {
      final channels = await StreamDecryptor.fetchCategoryChannels(
        endpoint: entry.value,
        categoryId: entry.key,
        customBaseUrl: 'https://fixture.example',
        httpFetcher: fixtureFetcher,
      );
      expect(channels, hasLength(1));
      expect(channels.first.id, 'playz_${entry.key}_${entry.key}_test_channel');
      expect(channels.first.name, '${entry.key.toUpperCase()} Test Channel');
      expect(channels.first.streamUrl, 'pro/${entry.key}_test.txt');
      expect(channels.first.category, entry.key);
    }

    expect(requestedUrls, hasLength(testDirectCategoryEndpoints.length));
    expect(requestedUrls.every((url) => url.startsWith('https://fixture.example/')), isTrue);
  });
}
