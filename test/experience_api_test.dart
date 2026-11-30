import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:myportofolio_mobile/models/experience.dart';
import 'package:myportofolio_mobile/services/api_client.dart';

const experienceJson = <String, dynamic>{
  'id': '9428acf0-9310-4047-a2ac-c1269659ab6b',
  'title': 'Software Engineer',
  'organization': 'Fasilkom UI',
  'description': 'Membangun aplikasi portofolio',
  'category': 'internship',
  'thumbnail': null,
  'started_at': '2026-11-30T08:00:00Z',
  'ended_at': null,
  'is_ongoing': true,
  'star_count': 2,
  'is_starred': false,
  'starred_by_names': 'alice, bob',
};

void main() {
  test(
    'Experience matches DRF defaults and never writes server-owned fields',
    () {
      final experience = Experience.fromJson(experienceJson);
      expect(experience.startedAt, DateTime.utc(2026, 11, 30, 8));
      expect(experience.endedAt, isNull);
      expect(experience.thumbnail, isEmpty);
      expect(experience.starCount, 2);
      expect(experience.toJson(), {
        'title': 'Software Engineer',
        'organization': 'Fasilkom UI',
        'description': 'Membangun aplikasi portofolio',
        'category': 'internship',
        'thumbnail': '',
      });
      final minimal = Experience.fromJson({
        'title': 'Minimal',
        'organization': 'UI',
        'description': 'Test',
      });
      expect(minimal.category, 'full-time');
      expect(minimal.thumbnail, isEmpty);
      expect(minimal.starCount, 0);
      expect(minimal.isStarred, isFalse);
      expect(minimal.starredByNames, isEmpty);
      expect(minimal.isOngoing, isTrue);
    },
  );

  test('Public Experience GET has no token and decodes UTF-8', () async {
    final api = ApiClient(
      baseUrl: 'https://backend.example/',
      client: MockClient((request) async {
        expect(
          request.url.toString(),
          'https://backend.example/api/v1/experiences/',
        );
        expect(request.method, 'GET');
        expect(request.headers.containsKey('Authorization'), isFalse);
        return http.Response.bytes(
          utf8.encode(
            jsonEncode([
              {...experienceJson, 'title': 'Ingénieur'},
            ]),
          ),
          200,
        );
      }),
    );
    addTearDown(api.close);
    expect((await api.getExperiences()).single.title, 'Ingénieur');
  });

  test('Experience POST uses token and only writable JSON fields', () async {
    final experience = Experience.fromJson(experienceJson);
    final api = ApiClient(
      client: MockClient((request) async {
        expect(request.method, 'POST');
        expect(request.url.path, '/api/v1/experiences/');
        expect(request.headers['Authorization'], 'Token owner-token');
        expect(request.headers['Content-Type'], contains('application/json'));
        expect(jsonDecode(request.body), experience.toJson());
        return http.Response(jsonEncode(experienceJson), 201);
      }),
    );
    addTearDown(api.close);
    expect(
      (await api.createExperience(experience, token: 'owner-token')).id,
      experience.id,
    );
  });

  for (final status in [400, 401, 403, 404, 500]) {
    test(
      'Experience GET and POST propagate typed HTTP $status errors',
      () async {
        final api = ApiClient(
          client: MockClient(
            (_) async => http.Response('private debug', status),
          ),
        );
        addTearDown(api.close);
        final matcher = throwsA(
          isA<ApiException>().having(
            (error) => error.statusCode,
            'status',
            status,
          ),
        );
        await expectLater(api.getExperiences(), matcher);
        await expectLater(
          api.createExperience(
            Experience.fromJson(experienceJson),
            token: 'expired',
          ),
          matcher,
        );
        expect(
          apiErrorMessage(ApiException(status, 'private debug')),
          isNot(contains('private debug')),
        );
      },
    );
  }
}
