import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:myportofolio_mobile/main.dart';
import 'package:myportofolio_mobile/screens/experience_detail_screen.dart';
import 'package:myportofolio_mobile/screens/experience_form.dart';
import 'package:myportofolio_mobile/screens/experience_list_screen.dart';
import 'package:myportofolio_mobile/screens/login_screen.dart';
import 'package:myportofolio_mobile/services/auth_state.dart';
import 'package:provider/provider.dart';

import 'experience_api_test.dart' show experienceJson;
import 'widget_test.dart' show field, tapText, login, pumpScreen, mockApi;

Future<void> fillExperience(WidgetTester tester) async {
  for (final entry in {
    'Title': 'New Experience',
    'Organization': 'UI',
    'Description': 'Saved in Django',
  }.entries) {
    await tester.ensureVisible(field(entry.key));
    await tester.enterText(field(entry.key), entry.value);
  }
}

void main() {
  testWidgets(
    'Public Experience list loads once and exposes all detail fields',
    (tester) async {
      var gets = 0;
      final api = mockApi((request) async {
        gets++;
        expect(request.headers.containsKey('Authorization'), isFalse);
        return http.Response(jsonEncode([experienceJson]), 200);
      });
      await pumpScreen(tester, api, const ExperienceListScreen());
      await tester.pumpAndSettle();
      await tapText(tester, 'Software Engineer');
      expect(find.byType(ExperienceDetailScreen), findsOneWidget);
      for (final label in [
        'ID',
        'Title',
        'Organization',
        'Description',
        'Category',
        'Thumbnail URL',
        'Started At',
        'Ended At',
        'Is Ongoing',
        'Star Count',
        'Is Starred',
        'Starred By Names',
      ]) {
        await tester.scrollUntilVisible(
          find.text(label),
          160,
          scrollable: find.byType(Scrollable).first,
        );
        expect(find.text(label), findsOneWidget);
      }
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(gets, 1);
    },
  );

  testWidgets('Experience loading, safe error, Retry, and empty refresh work', (
    tester,
  ) async {
    final pending = Completer<http.Response>();
    var gets = 0;
    final api = mockApi(
      (_) async => gets++ == 0 ? pending.future : http.Response('[]', 200),
    );
    await pumpScreen(tester, api, const ExperienceListScreen());
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    pending.complete(http.Response('private debug', 500));
    await tester.pumpAndSettle();
    expect(find.textContaining('private debug'), findsNothing);
    await tapText(tester, 'Coba Lagi');
    expect(find.text('Belum ada experience.'), findsOneWidget);
    await tester.drag(find.byType(SingleChildScrollView), const Offset(0, 400));
    await tester.pumpAndSettle();
    expect(gets, 3);
  });

  testWidgets('Home and drawer link Experience and guest add requires login', (
    tester,
  ) async {
    final api = mockApi((_) async => http.Response('[]', 200));
    await tester.pumpWidget(MyApp(apiClient: api));
    await tapText(tester, 'Lihat Experience');
    expect(find.byType(ExperienceListScreen), findsOneWidget);
    await tapText(tester, 'Tambah Experience');
    expect(find.byType(LoginScreen), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byType(ExperienceFormPage), findsNothing);
    await tester.tap(find.byTooltip('Open navigation menu'));
    await tester.pumpAndSettle();
    await tapText(tester, 'Tambah Experience');
    expect(find.byType(LoginScreen), findsOneWidget);
  });

  testWidgets(
    'Login, POST once, return and refresh immediately show new entry',
    (tester) async {
      var saved = false;
      var posts = 0;
      final api = mockApi((request) async {
        if (request.url.path.endsWith('/token/')) {
          return http.Response('{"token":"valid-token"}', 200);
        }
        if (request.method == 'POST') {
          posts++;
          expect(request.headers['Authorization'], 'Token valid-token');
          saved = true;
          return http.Response(
            jsonEncode({
              ...experienceJson,
              ...jsonDecode(request.body) as Map<String, dynamic>,
            }),
            201,
          );
        }
        return http.Response(
          jsonEncode(
            saved
                ? [
                    {...experienceJson, 'title': 'New Experience'},
                  ]
                : [],
          ),
          200,
        );
      });
      await pumpScreen(tester, api, const ExperienceListScreen());
      await tester.pumpAndSettle();
      await tapText(tester, 'Tambah Experience');
      await login(tester);
      await fillExperience(tester);
      await tapText(tester, 'Save');
      expect(posts, 1);
      expect(find.byType(ExperienceFormPage), findsNothing);
      expect(find.text('New Experience'), findsOneWidget);
      expect(find.textContaining('berhasil ditambahkan!'), findsOneWidget);
    },
  );

  testWidgets(
    'Experience validation blocks empty inputs and malformed thumbnail',
    (tester) async {
      var posts = 0;
      final api = mockApi((_) async {
        posts++;
        return http.Response('{}', 201);
      });
      await pumpScreen(tester, api, const ExperienceFormPage(), token: 'valid');
      await tapText(tester, 'Save');
      expect(find.text('Isian ini tidak boleh kosong!'), findsNWidgets(3));
      await fillExperience(tester);
      await tester.ensureVisible(field('Thumbnail URL (Optional)'));
      await tester.enterText(
        field('Thumbnail URL (Optional)'),
        'javascript:alert(1)',
      );
      await tapText(tester, 'Save');
      expect(
        find.text('Masukkan URL lengkap dengan http:// atau https://.'),
        findsOneWidget,
      );
      expect(posts, 0);
    },
  );

  testWidgets(
    '401 clears session, preserves input, and retries with a fresh token',
    (tester) async {
      var posts = 0;
      final api = mockApi((request) async {
        if (request.url.path.endsWith('/token/')) {
          return http.Response('{"token":"valid-token"}', 200);
        }
        if (request.method == 'GET') return http.Response('[]', 200);
        posts++;
        if (posts == 1) return http.Response('{}', 401);
        expect(request.headers['Authorization'], 'Token valid-token');
        return http.Response(jsonEncode(experienceJson), 201);
      });
      await pumpScreen(
        tester,
        api,
        const ExperienceFormPage(),
        token: 'expired',
      );
      await fillExperience(tester);
      await tapText(tester, 'Save');
      expect(find.byType(LoginScreen), findsOneWidget);
      expect(
        tester.element(find.byType(LoginScreen)).read<AuthState>().token,
        isNull,
      );
      await login(tester);
      await tester.pump(const Duration(seconds: 4));
      await tester.pumpAndSettle();
      expect(
        tester.widget<TextField>(field('Title')).controller!.text,
        'New Experience',
      );
      await tapText(tester, 'Save');
      expect(posts, 2);
      expect(find.byType(ExperienceListScreen), findsOneWidget);
    },
  );

  testWidgets('403 preserves Experience input without reporting success', (
    tester,
  ) async {
    await pumpScreen(
      tester,
      mockApi((_) async => http.Response('{}', 403)),
      const ExperienceFormPage(),
      token: 'visitor',
    );
    await fillExperience(tester);
    await tapText(tester, 'Save');
    expect(find.textContaining('(403)'), findsOneWidget);
    expect(find.textContaining('berhasil ditambahkan!'), findsNothing);
    expect(
      tester.widget<TextField>(field('Title')).controller!.text,
      'New Experience',
    );
  });
}
