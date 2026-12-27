import 'package:flutter/material.dart';

import '../../../core/network/clinic_api.dart';
import '../../../design_system/design_system.dart';

class ClinicDirectory extends StatefulWidget {
  const ClinicDirectory(this.api, this.onSelect, {super.key});
  final ClinicApi api;
  final ValueChanged<Json> onSelect;

  @override
  State<ClinicDirectory> createState() => _ClinicDirectoryState();
}

class _ClinicDirectoryState extends State<ClinicDirectory> {
  final query = TextEditingController();
  late Future<List<Json>> results = widget.api.search('');

  @override
  void dispose() {
    query.dispose();
    super.dispose();
  }

  void search() {
    final request = widget.api.search(query.text.trim());
    setState(() {
      results = request;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Text(
          widget.api.name == null ? 'احجز زيارتك' : 'أهلًا، ${widget.api.name}',
          style: theme.textTheme.headlineSmall?.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 6),
        const Text('اختر الطبيب والخدمة لمعرفة الأيام المتاحة.'),
        const SizedBox(height: 20),
        TextField(
          controller: query,
          textInputAction: TextInputAction.search,
          onSubmitted: (_) => search(),
          decoration: InputDecoration(
            hintText: 'طبيب، تخصص أو فرع',
            suffixIcon: IconButton(
              onPressed: search,
              tooltip: 'بحث',
              icon: const Icon(Icons.search),
            ),
          ),
        ),
        const SizedBox(height: 24),
        FutureBuilder<List<Json>>(
          future: results,
          builder: (context, snapshot) {
            if (snapshot.connectionState != ConnectionState.done) {
              return const LinearProgressIndicator();
            }
            if (snapshot.hasError) {
              return Column(
                children: [
                  Text(apiMessage(snapshot.error!)),
                  TextButton(
                    onPressed: search,
                    child: const Text('إعادة المحاولة'),
                  ),
                ],
              );
            }
            if (snapshot.data!.isEmpty) {
              return Column(
                children: [
                  const Text('لم نجد نتائج لهذا البحث'),
                  TextButton(
                    onPressed: () {
                      query.clear();
                      search();
                    },
                    child: const Text('عرض الكل'),
                  ),
                ],
              );
            }
            return Column(
              children: [
                for (final item in snapshot.data!)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 14),
                    child: Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Row(
                              children: [
                                CircleAvatar(
                                  backgroundColor:
                                      theme.colorScheme.primaryContainer,
                                  child: Icon(
                                    Icons.medical_services_outlined,
                                    color: theme.colorScheme.primary,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        item['doctor'] as String,
                                        style: theme.textTheme.titleMedium
                                            ?.copyWith(
                                              fontWeight: FontWeight.bold,
                                            ),
                                      ),
                                      Text(
                                        '${item['specialty']}  ·  ${item['branch']}',
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            const Divider(height: 28),
                            Text(
                              '${item['service']}  ·  ${item['price_yer']} ر.ي',
                            ),
                            const SizedBox(height: 12),
                            AafiatakButton.tonal(
                              label: 'عرض الأيام المتاحة',
                              onPressed: () => widget.onSelect(item),
                            ),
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
