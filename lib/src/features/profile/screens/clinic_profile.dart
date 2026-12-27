import 'package:flutter/material.dart';

import '../../../core/network/clinic_api.dart';
import '../../../design_system/design_system.dart';

class ClinicProfile extends StatefulWidget {
  const ClinicProfile(this.api, this.onLogout, {super.key});
  final ClinicApi api;
  final VoidCallback onLogout;

  @override
  State<ClinicProfile> createState() => _ClinicProfileState();
}

class _ClinicProfileState extends State<ClinicProfile> {
  late final name = TextEditingController(text: widget.api.name);
  bool busy = false;
  String? message;

  @override
  void dispose() {
    name.dispose();
    super.dispose();
  }

  Future<void> submit({bool logout = false}) async {
    if (busy) return;
    setState(() {
      busy = true;
      message = null;
    });
    try {
      if (logout) {
        await widget.api.logout();
        widget.onLogout();
      } else {
        await widget.api.updateName(name.text.trim());
        message = 'تم حفظ الاسم';
      }
    } catch (e) {
      message = apiMessage(e);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.all(24),
    children: [
      Text('رقم الهاتف  ${widget.api.phone}'),
      const SizedBox(height: 16),
      TextField(
        controller: name,
        enabled: !busy,
        maxLength: 60,
        decoration: const InputDecoration(labelText: 'الاسم'),
      ),
      if (message != null) Text(message!),
      const SizedBox(height: 16),
      AafiatakButton.primary(
        label: 'حفظ الاسم',
        onPressed: busy ? null : () => submit(),
      ),
      const SizedBox(height: 16),
      AafiatakButton.secondary(
        label: 'تسجيل الخروج',
        onPressed: busy ? null : () => submit(logout: true),
      ),
    ],
  );
}
