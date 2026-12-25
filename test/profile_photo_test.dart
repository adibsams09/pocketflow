import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mybudget_flutter/l10n/app_language.dart';
import 'package:mybudget_flutter/models/student_profile.dart';
import 'package:mybudget_flutter/providers/profile_provider.dart';
import 'package:mybudget_flutter/repositories/profile_photo_repository.dart';
import 'package:mybudget_flutter/repositories/profile_repository.dart';
import 'package:mybudget_flutter/theme/app_theme.dart';
import 'package:mybudget_flutter/utils/error_messages.dart';
import 'package:mybudget_flutter/utils/profile_photo.dart';
import 'package:mybudget_flutter/widgets/cat_avatar.dart';
import 'package:mybudget_flutter/widgets/profile_avatar.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show StorageException;

import 'design_c1_test.dart' show loadAppFonts;

// 25/12/2026: the student's own profile photo (migration 0011).
// Fake storage only; no Supabase and no real gallery.

StudentProfile _profile({String? cat, String? photo}) => StudentProfile(
      id: 'u1',
      fullName: 'Nur Aisyah',
      email: 'a@example.com',
      university: 'UPSI',
      programme: 'IT',
      yearOfStudy: 3,
      currentSemester: 6,
      mainFinancialSource: 'ptptn',
      avatarKey: cat,
      photoPath: photo,
    );

class FakeProfiles implements ProfileRepository {
  FakeProfiles(this.row);
  StudentProfile row;
  @override
  Future<StudentProfile?> fetchCurrentProfile() async => row;
  @override
  Future<void> setAvatar(String? key) async => row = row.withAvatar(key);
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class FakePhotos implements ProfilePhotoRepository {
  final files = <String, Uint8List>{};
  Object? error;
  int removed = 0;
  @override
  Future<Uint8List> download(String path) async => files[path] ?? (throw const StorageException('Object not found'));
  @override
  Future<String> save(Uint8List png) async {
    if (error != null) throw error!;
    files.clear();
    files['u1/2.png'] = png;
    return 'u1/2.png';
  }

  @override
  Future<void> remove() async {
    removed++;
    files.clear();
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// A picture with a red left third, green middle and blue right third.
Future<Uint8List> stripes(int width, int height) async {
  final recorder = ui.PictureRecorder();
  final canvas = ui.Canvas(recorder);
  for (final (i, c) in [Colors.red, Colors.green, Colors.blue].indexed) {
    canvas.drawRect(ui.Rect.fromLTWH(width / 3 * i, 0, width / 3, height.toDouble()), ui.Paint()..color = c);
  }
  final image = await recorder.endRecording().toImage(width, height);
  return (await image.toByteData(format: ui.ImageByteFormat.png))!.buffer.asUint8List();
}

Future<ui.Image> decode(Uint8List bytes) async =>
    (await (await ui.instantiateImageCodec(bytes)).getNextFrame()).image;

void main() {
  setUpAll(loadAppFonts);
  late Uint8List picture;

  testWidgets('a photo becomes a small square from the middle', (tester) async {
    await tester.runAsync(() async {
      final wide = await decode(await squareProfilePhoto(await stripes(1500, 500)));
      expect((wide.width, wide.height), (384, 384));
      final pixel = (await wide.toByteData())!.buffer.asUint8List();
      expect(pixel[1], greaterThan(pixel[0])); // green, not the red left part
      expect(pixel[1], greaterThan(pixel[2]));
      // A small picture is not made larger.
      final small = await decode(await squareProfilePhoto(await stripes(90, 120)));
      expect((small.width, small.height), (90, 90));
      await expectLater(
          squareProfilePhoto(Uint8List.fromList([1, 2, 3])), throwsA(isA<UnreadablePhotoException>()));
    });
  });

  testWidgets('provider: load, replace, remove, and forget on logout', (tester) async {
    await tester.runAsync(() async {
      picture = await stripes(60, 60);
      final photos = FakePhotos()..files['u1/1.png'] = picture;
      final p = ProfileProvider(repository: FakeProfiles(_profile(cat: 'oyen', photo: 'u1/1.png')), photos: photos);
      await p.loadFor('u1');
      expect(p.photo, picture);

      await p.setPhoto(await stripes(300, 100));
      expect(p.profile!.photoPath, 'u1/2.png');
      expect(p.photo, photos.files['u1/2.png']);

      await p.removePhoto();
      expect(p.photo, isNull);
      expect(p.profile!.avatarKey, 'oyen'); // the cat is back

      await p.setPhoto(picture);
      await p.setAvatar('tabby');
      expect(p.photo, isNull);
      expect(p.profile!.photoPath, isNull);
      expect(photos.removed, 2);

      await p.setPhoto(picture);
      p.clear();
      expect(p.photo, isNull);
    });
  });

  testWidgets('provider: a photo that cannot be loaded is not an error', (tester) async {
    await tester.runAsync(() async {
      final p = ProfileProvider(repository: FakeProfiles(_profile(photo: 'u1/1.png')), photos: FakePhotos());
      await p.loadFor('u1');
      expect(p.photo, isNull);
      expect(p.error, isNull);
      expect(p.profile, isNotNull);
    });
  });

  test('errors are explained', () {
    LanguageProvider(AppLanguage.en);
    expect(friendlyErrorMessage(const UnreadablePhotoException()), contains('picture cannot be used'));
    expect(friendlyErrorMessage(const StorageException('Bucket not found')), contains('migration'));
  });

  Future<(ProfileProvider, FakePhotos)> openSheet(WidgetTester tester,
      {StudentProfile? profile, Uint8List? picked, AppLanguage language = AppLanguage.en, Object? error}) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 1400);
    addTearDown(tester.view.reset);
    addTearDown(() => LanguageProvider(AppLanguage.en));
    final photos = FakePhotos()..error = error;
    late ProfileProvider provider;
    await tester.runAsync(() async {
      picture = await stripes(60, 60);
      photos.files['u1/1.png'] = picture;
      provider = ProfileProvider(repository: FakeProfiles(profile ?? _profile()), photos: photos);
      await provider.loadFor('u1');
    });
    await tester.pumpWidget(MultiProvider(
      providers: [
        ChangeNotifierProvider(lazy: false, create: (_) => LanguageProvider(language)),
        ChangeNotifierProvider.value(value: provider),
      ],
      child: MaterialApp(
        theme: buildAppTheme(),
        builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(textScaler: const TextScaler.linear(1.3)), child: child!),
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => showAvatarPicker(context, pickPhoto: () async => picked),
              child: const Text('open'),
            ),
          ),
        ),
      ),
    ));
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    return (provider, photos);
  }

  /// Lets real picture decoding finish, then draws the result.
  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 5; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 60)));
      await tester.pump();
    }
    await tester.pumpAndSettle();
  }

  for (final (language, label) in [(AppLanguage.en, 'Use my own photo'), (AppLanguage.ms, 'Guna gambar sendiri')]) {
    testWidgets('sheet: choosing a photo saves it and closes (${language.code})', (tester) async {
      late Uint8List bytes;
      await tester.runAsync(() async => bytes = await stripes(90, 60));
      final (provider, _) = await openSheet(tester, picked: bytes, language: language);
      await tester.tap(find.text(label));
      await settle(tester);
      expect(provider.photo, isNotNull);
      expect(find.text(label), findsNothing);
    });
  }

  testWidgets('sheet: cancelling the gallery changes nothing', (tester) async {
    final (provider, _) = await openSheet(tester);
    await tester.tap(find.text('Use my own photo'));
    await settle(tester);
    expect(provider.photo, isNull);
    expect(find.text('Use my own photo'), findsOneWidget);
  });

  testWidgets('sheet: a failed upload is explained and the sheet stays open', (tester) async {
    late Uint8List bytes;
    await tester.runAsync(() async => bytes = await stripes(90, 60));
    final (provider, _) = await openSheet(tester, picked: bytes, error: const StorageException('Bucket not found'));
    await tester.tap(find.text('Use my own photo'));
    await settle(tester);
    expect(find.textContaining('The database needs an update'), findsOneWidget);
    expect(provider.photo, isNull);
  });

  testWidgets('sheet: remove the photo, back to the cat', (tester) async {
    final (provider, photos) = await openSheet(tester, profile: _profile(cat: 'oyen', photo: 'u1/1.png'));
    await tester.tap(find.text('Remove photo'));
    await settle(tester);
    expect(provider.profile!.photoPath, isNull);
    expect(photos.removed, 1);
  });

  testWidgets('avatar: photo first, then cat, then initials', (tester) async {
    await tester.runAsync(() async => picture = await stripes(60, 60));
    Future<void> show(StudentProfile p, Uint8List? photo) => tester.pumpWidget(
        MaterialApp(home: Center(child: ProfileAvatar(profile: p, photo: photo, size: 64))));
    await show(_profile(cat: 'oyen', photo: 'u1/1.png'), picture);
    expect(find.byType(Image), findsOneWidget);
    expect(tester.getSize(find.byType(Image)), const Size(64, 64));
    await show(_profile(cat: 'oyen', photo: 'u1/1.png'), null); // offline
    expect(find.byType(CatAvatar), findsOneWidget);
    await show(_profile(photo: 'u1/1.png'), null);
    expect(find.text('NA'), findsOneWidget);
  });
}
