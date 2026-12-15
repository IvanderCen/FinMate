import 'package:finmate/screens/onboarding_page.dart';
import 'package:finmate/services/auth_service.dart';
import 'package:finmate/services/balance_service.dart';
import 'package:finmate/services/user_service.dart';
import 'package:finmate/widgets/money_field.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fakes.dart';
import '../helpers/keypad.dart';
import '../helpers/pump.dart';

void main() {
  setUpAll(disableFontDownloads);

  late FakeUserRepository userRepo;
  late UserService service;

  setUp(() {
    final authRepo = FakeAuthRepository();
    userRepo = FakeUserRepository();
    final auth = AuthService(auth: authRepo, users: userRepo);
    service = UserService(
      repo: userRepo,
      auth: auth,
      balance: BalanceService(
        transactions: FakeTransactionRepository(),
        users: userRepo,
        goals: FakeSavingGoalRepository(),
        auth: auth,
      ),
    );
  });

  Future<void> open(WidgetTester tester, {String name = 'Budi Santoso'}) {
    tester.view.physicalSize = const Size(800, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    return tester.pumpWidget(
      MaterialApp(
        home: OnboardingPage(userName: name, userService: service),
      ),
    );
  }

  testWidgets('menyapa dengan nama depan', (tester) async {
    await open(tester);
    expect(find.text('Selamat datang, Budi!'), findsOneWidget);
  });

  testWidgets('nama kosong -> "Pengguna"', (tester) async {
    await open(tester, name: '  ');
    expect(find.text('Selamat datang, Pengguna!'), findsOneWidget);
  });

  testWidgets('simpan tanpa isi saldo -> snackbar, tidak menulis data', (
    tester,
  ) async {
    await open(tester);
    await tester.tap(find.text('Simpan & Mulai'));
    await tester.pump();

    expect(
      find.text('Isi saldo awal, atau pilih "Lewati dulu".'),
      findsOneWidget,
    );
    expect(userRepo.merges, isEmpty);
  });

  testWidgets('simpan dengan saldo -> initial_balance dan onboarding_done', (
    tester,
  ) async {
    await open(tester);
    await isiLewatKeypad(tester, find.byType(MoneyField), 1500000);
    expect(find.text('Rp 1.500.000'), findsOneWidget);
    expect(find.text('Satu juta lima ratus ribu rupiah'), findsOneWidget);
    await tester.tap(find.text('Simpan & Mulai'));
    await tester.pump();
    await tester.pump();

    final data = userRepo.merges.single;
    expect(data['initial_balance'], 1500000);
    expect(data['onboarding_done'], isTrue);
  });

  testWidgets('sebelum diisi, ada petunjuk mengetuk kolom saldo', (
    tester,
  ) async {
    await open(tester);
    expect(
      find.text('Ketuk kolom di atas untuk mengisi saldo awal.'),
      findsOneWidget,
    );
  });

  testWidgets('lewati -> hanya onboarding_done, saldo awal tidak diubah', (
    tester,
  ) async {
    await open(tester);
    await tester.tap(find.text('Lewati dulu, atur nanti'));
    await tester.pump();
    await tester.pump();

    final data = userRepo.merges.single;
    expect(data['onboarding_done'], isTrue);
    expect(data.containsKey('initial_balance'), isFalse);
  });
}
