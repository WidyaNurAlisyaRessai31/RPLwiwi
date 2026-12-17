import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:utswiwi/app.dart';
import 'package:utswiwi/data/app_database.dart';

void main() {
  testWidgets('Manik Aksesoris displays separate username and password fields',
      (tester) async {
    await tester.pumpWidget(const ManikAksesorisApp());
    expect(find.text('Username atau Email'), findsOneWidget);
    expect(find.text('Password'), findsOneWidget);
    expect(find.text('LOGIN'), findsOneWidget);
  });

  testWidgets('Registration view displays Gmail verification helper text',
      (tester) async {
    await tester.pumpWidget(const ManikAksesorisApp());
    await tester.tap(find.text('Belum punya akun? Daftar sekarang'));
    await tester.pumpAndSettle();

    expect(find.text('Buat Akun Baru'), findsOneWidget);
    expect(find.text('Email'), findsOneWidget);
    expect(
      find.text('Link verifikasi akan dikirim ke Gmail Anda'),
      findsOneWidget,
    );
    expect(find.widgetWithText(ElevatedButton, 'DAFTAR'), findsOneWidget);
  });

  group('AppDatabase email uniqueness and verification', () {
    late Directory tempDir;

    setUpAll(() async {
      sqfliteFfiInit();
      databaseFactory = databaseFactoryFfi;
      tempDir = await Directory.systemTemp.createTemp('manik_db_test_');
      await databaseFactory.setDatabasesPath(tempDir.path);
    });

    tearDownAll(() async {
      final db = await AppDatabase.instance.db;
      await db.close();
      if (await tempDir.exists()) {
        await tempDir.delete(recursive: true);
      }
    });

    test('blocks duplicate email case-insensitively and tracks verification',
        () async {
      final db = AppDatabase.instance;

      final firstErr = await db.register(
        'Wiwi Test',
        'wiwi_user',
        'wiwi.test@gmail.com',
        'rahasia123',
        firebaseUid: 'uid-1',
        emailVerified: false,
      );
      expect(firstErr, isNull);

      final created = await db.findUserByEmail('wiwi.test@gmail.com');
      expect(created, isNotNull);
      expect(created!['email_terverifikasi'], 0);
      expect(created['firebase_uid'], 'uid-1');

      // Email yang sama (meski huruf besar/kecil berbeda) harus ditolak.
      final dupEmailErr = await db.register(
        'Wiwi Lain',
        'wiwi_lain',
        'Wiwi.Test@Gmail.com',
        'rahasia123',
      );
      expect(
        dupEmailErr,
        'Email sudah terdaftar. Tidak dapat mendaftar lagi dengan email yang sama.',
      );

      // Verifikasi email memperbarui status ke 1.
      await db.markEmailVerified(
        created['id_pengguna'] as int,
        firebaseUid: 'uid-1',
      );
      final verified = await db.userById(created['id_pengguna'] as int);
      expect(verified!['email_terverifikasi'], 1);
    });
  });
}
