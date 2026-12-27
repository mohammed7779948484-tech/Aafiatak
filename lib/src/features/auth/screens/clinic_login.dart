import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../app/patient_shell.dart';
import '../../../core/network/clinic_api.dart';
import '../../../design_system/design_system.dart';

class ClinicLogin extends StatefulWidget {
  const ClinicLogin(this.api, {super.key});
  final ClinicApi api;

  @override
  State<ClinicLogin> createState() => _ClinicLoginState();
}

class _ClinicLoginState extends State<ClinicLogin> {
  final phone = TextEditingController();
  final code = TextEditingController();
  bool waiting = false;
  bool busy = false;
  int digits = 6;
  int retry = 0;
  Timer? timer;
  String? error;

  @override
  void dispose() {
    timer?.cancel();
    phone.dispose();
    code.dispose();
    super.dispose();
  }

  Future<void> submit({bool resend = false}) async {
    if (busy) return;
    if (!RegExp(r'^7[0-9]{8}$').hasMatch(phone.text)) {
      setState(() => error = 'أدخل رقمًا من تسعة أرقام يبدأ بـ 7');
      return;
    }
    if (waiting && !resend && code.text.length != digits) {
      setState(() => error = 'أدخل الرمز المكوّن من $digits أرقام');
      return;
    }
    setState(() {
      busy = true;
      error = null;
    });
    try {
      if (!waiting || resend) {
        final info = await widget.api.requestOtp(phone.text);
        if (!mounted) return;
        waiting = true;
        code.clear();
        digits = info['digits'] as int;
        retry = info['resend_in'] as int;
        timer?.cancel();
        timer = Timer.periodic(const Duration(seconds: 1), (timer) {
          if (retry > 0) setState(() => retry--);
          if (retry == 0) timer.cancel();
        });
      } else {
        await widget.api.verify(phone.text, code.text);
        if (mounted) Navigator.pop(context, true);
      }
    } catch (e) {
      error = apiMessage(e);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return PopScope(
      canPop: !busy,
      child: PatientShell.detail(
        title: 'تسجيل الدخول',
        body: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            const SizedBox(height: 32),
            Icon(
              waiting ? Icons.password : Icons.phone_android,
              size: 48,
              color: Theme.of(context).colorScheme.primary,
            ),
            const SizedBox(height: 24),
            Text(
              waiting ? 'أدخل رمز التحقق' : 'مرحبًا بك في عافيتك',
              style: text.headlineSmall,
            ),
            const SizedBox(height: 12),
            SelectableText(
              waiting
                  ? 'رمز الحساب ${phone.text} موجود في ملف العرض المحلي على الحاسوب. لم تُرسل رسالة واتساب.'
                  : 'نسخة جامعية محلية. استخدم 770000001 أو 770000002 لتجربة الحجز.',
            ),
            const SizedBox(height: 20),
            TextField(
              key: ValueKey(waiting ? 'otp' : 'phone'),
              controller: waiting ? code : phone,
              enabled: !busy,
              textDirection: TextDirection.ltr,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              maxLength: waiting ? digits : 9,
              decoration: InputDecoration(
                labelText: waiting ? 'رمز التحقق' : 'رقم الهاتف',
              ),
              onSubmitted: (_) => submit(),
            ),
            if (error != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Text(error!),
              ),
            AafiatakButton.primary(
              label: busy
                  ? 'لحظة من فضلك…'
                  : waiting
                  ? 'تحقق من الرمز'
                  : 'طلب الرمز',
              onPressed: busy ? null : () => submit(),
            ),
            if (waiting) ...[
              TextButton(
                onPressed: busy || retry > 0
                    ? null
                    : () => submit(resend: true),
                child: Text(
                  retry > 0 ? 'إعادة الإرسال بعد $retry ث' : 'إعادة الإرسال',
                ),
              ),
              TextButton(
                onPressed: busy
                    ? null
                    : () => setState(() {
                        timer?.cancel();
                        waiting = false;
                        error = null;
                      }),
                child: const Text('تغيير الرقم'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
