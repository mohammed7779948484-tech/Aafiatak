# Aafiatak

عافيتك مشروع جامعي لحجز مواعيد المرضى. النسخة الافتراضية تربط Flutter بخادم Laravel ولوحة Filament وقاعدة MariaDB محلية.
تعمل نسخة العرض ببيانات اصطناعية، مع رمز محلي للمصادقة والدفع عند الوصول إلى المنشأة.

ابدأ من [دليل التشغيل والمناقشة](docs/DEMO_AR.md) و[تقرير الاختبارات](docs/TEST_RESULTS_AR.md) و[مرجع واجهة الخادم](backend/README.md).

على جهاز المشروع الحالي شغّل `pwsh -File .\tools\aafiatak.ps1` ثم افتح [تطبيق المريض](http://127.0.0.1:8000/patient/) أو [الإدارة](http://127.0.0.1:8000/admin).
على جهاز جديد راجع شروط الإعداد في الدليل أولًا. تعيد الراية `--dart-define=LEGACY_UI=true` عرض نموذج العام السابق.

## Legacy UI baseline

- Flutter Material 3, light mode only
- Arabic locale and RTL-first layouts
- Burgundy Monochrome palette
- Bundled IBM Plex Sans Arabic typography at weights 400, 500, 600, and 700
- Native Material controls styled through `ThemeData`
- Shared UI components and seven patient-domain patterns
- Arabic strings written directly in Dart; no app gen-l10n or ARB layer
- Flutter Navigator for navigation
- `StatefulWidget`, `setState`, or `ValueNotifier` for local demo state

The visual source of truth is
`Aafiatak_High_Fidelity_Prototype_v3.0/`. Its 430px browser frame is only a
prototype preview technique; the Flutter app uses the available phone width.

## Requirements

- Flutter `>=3.47.0`
- Dart `>=3.13.0 <4.0.0`

## Run

```bash
flutter pub get
flutter run --dart-define=LEGACY_UI=true
```

## Verify

```bash
flutter test
flutter analyze
flutter build apk --debug
```

See `SETUP.md`, `DESIGN.md`, `architecture.md`,
`docs/design_system/README.md`, and `docs/ui_implementation_plan/README.md` for
the small set of project guides.
