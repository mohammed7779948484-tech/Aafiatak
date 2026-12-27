import 'package:flutter/material.dart';

import '../../../core/network/clinic_api.dart';
import '../../../design_system/design_system.dart';
import '../../booking/visit_date.dart';

class ClinicAppointments extends StatefulWidget {
  const ClinicAppointments(this.api, {super.key});
  final ClinicApi api;

  @override
  State<ClinicAppointments> createState() => _ClinicAppointmentsState();
}

class _ClinicAppointmentsState extends State<ClinicAppointments> {
  late Future<List<Json>> items = widget.api.appointments();
  bool busy = false;

  void refresh() {
    final request = widget.api.appointments();
    setState(() {
      items = request;
    });
  }

  Future<void> cancel(Json item) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('إلغاء الموعد؟'),
        content: Text(
          'سيعود مقعد يوم ${visitDate(item['date'] as String)} إلى الأيام المتاحة.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('الاحتفاظ بالموعد'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('تأكيد الإلغاء'),
          ),
        ],
      ),
    );
    if (!mounted || confirmed != true) return;
    setState(() => busy = true);
    try {
      await widget.api.cancel(item['id'] as int);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(apiMessage(e))));
      }
    } finally {
      if (mounted) {
        busy = false;
        refresh();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Row(
          children: [
            Expanded(
              child: Text('سجل المواعيد', style: theme.textTheme.titleLarge),
            ),
            IconButton(
              tooltip: 'تحديث المواعيد',
              onPressed: busy ? null : refresh,
              icon: const Icon(Icons.refresh),
            ),
          ],
        ),
        const SizedBox(height: 12),
        FutureBuilder<List<Json>>(
          future: items,
          builder: (context, snapshot) {
            if (snapshot.connectionState != ConnectionState.done) {
              return const LinearProgressIndicator();
            }
            if (snapshot.hasError) return Text(apiMessage(snapshot.error!));
            if (snapshot.data!.isEmpty) {
              return const Text('لا توجد مواعيد بعد. اختر خدمة من الرئيسية.');
            }
            return Column(
              children: [
                for (final item in snapshot.data!)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 16),
                    child: Card(
                      child: Padding(
                        padding: const EdgeInsets.all(18),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    'موعد رقم ${item['id']}',
                                    style: theme.textTheme.titleMedium,
                                  ),
                                ),
                                Text(
                                  item['status'] == 'cancelled'
                                      ? 'ملغى'
                                      : 'مؤكد',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: theme.colorScheme.primary,
                                  ),
                                ),
                              ],
                            ),
                            const Divider(height: 24),
                            Text('${item['doctor']}  ·  ${item['service']}'),
                            Text(
                              '${item['branch']}  ·  ${visitDate(item['date'] as String)}',
                            ),
                            Text(
                              'نافذة الوصول من ${item['start']} إلى ${item['end']}',
                            ),
                            Text(
                              '${item['price_yer']} ر.ي  ·  الدفع في المنشأة',
                            ),
                            if (item['can_cancel'] == true) ...[
                              const SizedBox(height: 14),
                              AafiatakButton.secondary(
                                label: 'إلغاء الموعد',
                                onPressed: busy ? null : () => cancel(item),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      ],
    );
  }
}
