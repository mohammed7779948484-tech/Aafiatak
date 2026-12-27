import 'package:flutter/material.dart';

import '../core/network/clinic_api.dart';
import '../features/appointments/screens/clinic_appointments.dart';
import '../features/auth/screens/clinic_login.dart';
import '../features/booking/screens/clinic_booking.dart';
import '../features/discovery/screens/clinic_directory.dart';
import '../features/profile/screens/clinic_profile.dart';
import 'patient_shell.dart';

class ConnectedPatientFlow extends StatefulWidget {
  const ConnectedPatientFlow({super.key, this.client});
  final ClinicApi? client;

  @override
  State<ConnectedPatientFlow> createState() => _ConnectedPatientFlowState();
}

class _ConnectedPatientFlowState extends State<ConnectedPatientFlow> {
  late final api = widget.client ?? ClinicApi();
  PatientTab tab = PatientTab.home;

  @override
  void initState() {
    super.initState();
    api.onExpired = () {
      if (!mounted) return;
      Navigator.popUntil(context, (route) => route.isFirst);
      home();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('انتهت الجلسة، سجّل الدخول من جديد')),
      );
    };
  }

  void home() {
    if (mounted) setState(() => tab = PatientTab.home);
  }

  @override
  void dispose() {
    api.onExpired = null;
    if (widget.client == null) api.dispose();
    super.dispose();
  }

  Future<bool> login() async {
    if (api.signedIn) return true;
    final success = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => ClinicLogin(api)),
    );
    if (success == true && mounted) setState(() {});
    return success == true;
  }

  Future<void> select(PatientTab next) async {
    if (next != PatientTab.home && !await login()) return;
    if (mounted) setState(() => tab = next);
  }

  Future<void> book(Json item) async {
    if (!await login() || !mounted) return;
    final booking = await Navigator.push<Json>(
      context,
      MaterialPageRoute(builder: (_) => ClinicBooking(api, item)),
    );
    if (booking == null || !mounted) return;
    setState(() => tab = PatientTab.appointments);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('تم تأكيد الموعد رقم ${booking['id']}')),
    );
  }

  @override
  Widget build(BuildContext context) => PatientShell.root(
    title: tab == PatientTab.home ? '' : tab.label,
    activeTab: tab,
    onTabSelected: select,
    body: switch (tab) {
      PatientTab.home => ClinicDirectory(api, book),
      PatientTab.appointments => ClinicAppointments(api),
      PatientTab.profile => ClinicProfile(api, home),
    },
  );
}
