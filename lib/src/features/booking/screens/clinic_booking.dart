import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';

import '../../../app/patient_shell.dart';
import '../../../core/network/clinic_api.dart';
import '../../../design_system/design_system.dart';
import '../visit_date.dart';

class ClinicBooking extends StatefulWidget {
  const ClinicBooking(this.api, this.offer, {super.key});
  final ClinicApi api;
  final Json offer;

  @override
  State<ClinicBooking> createState() => _ClinicBookingState();
}

class _ClinicBookingState extends State<ClinicBooking> {
  late Future<List<Json>> days = load();
  Json? selected;
  String? requestId;
  String? error;
  bool busy = false;

  Future<List<Json>> load() =>
      widget.api.availability(widget.offer['id'] as int);

  void refresh() => setState(() {
    selected = null;
    days = load();
    requestId = null;
  });

  Future<void> book() async {
    if (busy || selected == null) return;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      // تبقى المحاولة بنفس المفتاح إذا ضاع الرد بعد حفظ الحجز.
      requestId ??= const Uuid().v4();
      final result = await widget.api.book(selected!['id'] as int, requestId!);
      if (mounted) Navigator.pop(context, result);
    } catch (e) {
      if (!mounted) return;
      error = apiMessage(e);
      if (e is DioException && e.response?.statusCode == 409) refresh();
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final offer = widget.offer;
    final theme = Theme.of(context);
    return PopScope(
      canPop: !busy,
      child: PatientShell.detail(
        title: 'اختر يوم الزيارة',
        body: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Text(
              offer['doctor'] as String,
              style: theme.textTheme.headlineSmall,
            ),
            Text('${offer['service']}  ·  ${offer['branch']}'),
            const SizedBox(height: 16),
            Text(
              '${offer['price_yer']} ر.ي  ·  الدفع في المنشأة',
              style: theme.textTheme.titleMedium,
            ),
            const SizedBox(height: 12),
            const Text(
              'نافذة الوصول تحدد متى تحضر إلى الفرع. قد يختلف وقت الدخول إلى الطبيب.',
            ),
            const SizedBox(height: 16),
            if (error != null)
              Text(error!, style: TextStyle(color: theme.colorScheme.primary)),
            FutureBuilder<List<Json>>(
              future: days,
              builder: (context, snapshot) {
                if (snapshot.connectionState != ConnectionState.done) {
                  return const LinearProgressIndicator();
                }
                if (snapshot.hasError) {
                  return Column(
                    children: [
                      Text(apiMessage(snapshot.error!)),
                      TextButton(
                        onPressed: refresh,
                        child: const Text('إعادة المحاولة'),
                      ),
                    ],
                  );
                }
                if (snapshot.data!.isEmpty) {
                  return const Text('لا توجد أيام منشورة حاليًا');
                }
                return Column(
                  children: [
                    for (final day in snapshot.data!)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Card(
                          child: ListTile(
                            selected: day == selected,
                            enabled: !busy && day['remaining'] != 0,
                            title: Text(visitDate(day['date'] as String)),
                            subtitle: Text(
                              '${day['start']} – ${day['end']}',
                              textDirection: TextDirection.ltr,
                              textAlign: TextAlign.right,
                            ),
                            trailing: day == selected
                                ? const Icon(Icons.check_circle)
                                : Text(
                                    day['remaining'] == 0
                                        ? 'مكتمل'
                                        : 'المتبقي ${day['remaining']}',
                                  ),
                            onTap: () => setState(() {
                              if (selected != day) requestId = null;
                              selected = day;
                              error = null;
                            }),
                          ),
                        ),
                      ),
                  ],
                );
              },
            ),
          ],
        ),
        bottomAction: AafiatakButton.primary(
          label: busy
              ? 'جارٍ الحجز…'
              : selected == null
              ? 'اختر يومًا أولًا'
              : 'تأكيد حجز ${visitDate(selected!['date'] as String)}',
          onPressed: selected == null || busy ? null : book,
        ),
      ),
    );
  }
}
