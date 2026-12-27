import 'package:aafiatak/src/app/connected_patient_flow.dart';
import 'package:aafiatak/src/core/network/clinic_api.dart';
import 'package:aafiatak/src/design_system/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';

// بديل للشبكة فقط. نختبر التنقل والأزرار دون تغيير قاعدة بيانات العرض.
class FakeClinicApi extends ClinicApi {
  String? searchText;
  int? booked;
  bool cancelled = false;

  @override
  Future<List<Json>> search(String text) async {
    searchText = text;
    if (text == 'غائب') return [];
    return [
      {
        'id': 5,
        'doctor': 'د. سامي',
        'specialty': 'طب الأطفال',
        'service': 'متابعة',
        'price_yer': 7000,
        'branch': 'حدة',
      },
    ];
  }

  @override
  Future<Json> requestOtp(String number) async => {
    'digits': 6,
    'resend_in': 30,
  };

  @override
  Future<void> verify(String number, String code) async {
    name = 'أحمد';
    phone = number;
  }

  @override
  Future<List<Json>> availability(int id) async => [
    {
      'id': 7,
      'date': '2027-09-14',
      'start': '09:00',
      'end': '09:30',
      'remaining': 1,
    },
    {
      'id': 8,
      'date': '2027-09-18',
      'start': '11:00',
      'end': '11:30',
      'remaining': 0,
    },
  ];

  @override
  Future<Json> book(int window, String key) async {
    booked = window;
    return {'id': 51};
  }

  @override
  Future<List<Json>> appointments() async => booked == null
      ? []
      : [
          {
            'id': 51,
            'doctor': 'د. سامي',
            'service': 'متابعة',
            'branch': 'حدة',
            'price_yer': 7000,
            'date': '2027-09-14',
            'start': '09:00',
            'end': '09:30',
            'status': cancelled ? 'cancelled' : 'confirmed',
            'can_cancel': !cancelled,
          },
        ];

  @override
  Future<void> cancel(int id) async {
    cancelled = id == 51;
  }
}

void main() {
  late FakeClinicApi api;
  setUp(() {
    api = FakeClinicApi();
  });
  tearDown(() {
    api.dispose();
  });

  Future<void> start(WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        theme: AafiatakTheme.light,
        locale: const Locale('ar'),
        supportedLocales: const [Locale('ar')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        home: ConnectedPatientFlow(client: api),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> tapText(WidgetTester tester, String label) async {
    await tester.tap(find.text(label).last);
    await tester.pumpAndSettle();
  }

  testWidgets('W01 a search with no results can be cleared', (tester) async {
    await start(tester);
    await tester.enterText(find.byType(TextField), 'غائب');
    await tester.tap(find.byTooltip('بحث'));
    await tester.pumpAndSettle();
    expect(api.searchText, 'غائب');
    expect(find.text('لم نجد نتائج لهذا البحث'), findsOneWidget);
    await tapText(tester, 'عرض الكل');
    expect(find.text('د. سامي'), findsOneWidget);
  });

  testWidgets('W02 guests must log in and a bad phone is rejected', (
    tester,
  ) async {
    await start(tester);
    await tapText(tester, 'مواعيدي');
    await tester.enterText(find.byKey(const ValueKey('phone')), '123');
    await tapText(tester, 'طلب الرمز');
    expect(find.textContaining('تسعة أرقام'), findsOneWidget);
    expect(api.signedIn, isFalse);
  });

  testWidgets(
    'W03 login returns to the intended booking and preserves the date',
    (tester) async {
      await start(tester);
      await tapText(tester, 'عرض الأيام المتاحة');
      await tester.enterText(find.byKey(const ValueKey('phone')), '770000001');
      await tapText(tester, 'طلب الرمز');
      await tester.enterText(find.byKey(const ValueKey('otp')), '123456');
      await tapText(tester, 'تحقق من الرمز');
      await tapText(tester, '14 سبتمبر 2027');
      await tapText(tester, 'تأكيد حجز 14 سبتمبر 2027');
      expect(api.booked, 7);
      expect(find.textContaining('حدة  ·  14 سبتمبر 2027'), findsOneWidget);
      expect(find.text('مؤكد'), findsOneWidget);
    },
  );

  testWidgets('W04 full day cannot be selected', (tester) async {
    api.name = 'أحمد';
    await start(tester);
    await tapText(tester, 'عرض الأيام المتاحة');
    await tapText(tester, '18 سبتمبر 2027');
    expect(find.text('اختر يومًا أولًا'), findsOneWidget);
    expect(api.booked, isNull);
  });

  testWidgets('W05 cancellation requires confirmation and refreshes the list', (
    tester,
  ) async {
    api.name = 'أحمد';
    api.booked = 7;
    await start(tester);
    await tapText(tester, 'مواعيدي');
    await tapText(tester, 'إلغاء الموعد');
    expect(api.cancelled, isFalse);
    await tapText(tester, 'تأكيد الإلغاء');
    expect(api.cancelled, isTrue);
    expect(find.text('ملغى'), findsOneWidget);
    expect(find.text('إلغاء الموعد'), findsNothing);
  });
}
