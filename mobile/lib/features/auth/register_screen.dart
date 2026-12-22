import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/l10n/strings.dart';
import '../../core/theme.dart';
import '../../core/utils.dart';
import '../../data/models/app_user.dart';
import '../../data/models/payment.dart' show isValidEgyptMobile;
import '../../data/providers.dart';
import '../../data/repositories/auth_repository.dart';
import '../../shared/widgets/arabic_input.dart';
import 'auth_scaffold.dart';

class RegisterScreen extends ConsumerStatefulWidget {
  const RegisterScreen({super.key});

  @override
  ConsumerState<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends ConsumerState<RegisterScreen> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _phone = TextEditingController();
  final _password = TextEditingController();
  UserRole _role = UserRole.customer;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _phone.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    final s = S.of(context);
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await ref.read(authRepoProvider).register(
            name: _name.text,
            email: _email.text,
            password: _password.text,
            role: _role,
            phone: toLatinDigits(_phone.text.trim()),
          );
    } on AuthException catch (e) {
      if (mounted) setState(() => _error = s.authError(e.code));
    } catch (_) {
      if (mounted) setState(() => _error = s.authError(''));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    return AuthScaffold(
      child: Form(
        key: _form,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SegmentedButton<UserRole>(
              segments: [
                ButtonSegment(
                  value: UserRole.customer,
                  icon: const Icon(Icons.event_available_rounded),
                  label: Text(s.imCustomer),
                ),
                ButtonSegment(
                  value: UserRole.owner,
                  icon: const Icon(Icons.storefront_rounded),
                  label: Text(s.imOwner),
                ),
              ],
              selected: {_role},
              onSelectionChanged: (v) => setState(() => _role = v.first),
            ),
            const SizedBox(height: 18),
            AutoDirection(
              controller: _name,
              builder: (_, dir) => TextFormField(
                controller: _name,
                textDirection: dir,
                textCapitalization: TextCapitalization.words,
                decoration: InputDecoration(
                  labelText: s.fullName,
                  prefixIcon: const Icon(Icons.person_outline_rounded),
                ),
                validator: (v) => (v == null || v.trim().isEmpty) ? s.required : null,
              ),
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _email,
              keyboardType: TextInputType.emailAddress,
              decoration: InputDecoration(
                labelText: s.email,
                prefixIcon: const Icon(Icons.mail_outline_rounded),
              ),
              validator: (v) =>
                  (v == null || !v.contains('@')) ? s.invalidEmail : null,
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _phone,
              keyboardType: TextInputType.phone,
              textDirection: TextDirection.ltr,
              inputFormatters: const [ArabicDigitsFormatter()],
              maxLength: 11,
              decoration: InputDecoration(
                labelText: s.mobile,
                helperText: s.mobileHelp,
                counterText: '',
                prefixIcon: const Icon(Icons.phone_iphone_rounded),
              ),
              validator: (v) =>
                  isValidEgyptMobile(toLatinDigits(v?.trim() ?? '')) ? null : s.invalidPhone,
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _password,
              obscureText: true,
              decoration: InputDecoration(
                labelText: s.password,
                prefixIcon: const Icon(Icons.lock_outline_rounded),
              ),
              validator: (v) => (v == null || v.length < 6) ? s.shortPassword : null,
              onFieldSubmitted: (_) => _submit(),
            ),
            if (_error != null) ...[
              const SizedBox(height: 12),
              Text(_error!, style: TextStyle(color: AppColors.danger)),
            ],
            const SizedBox(height: 22),
            FilledButton(
              onPressed: _busy ? null : _submit,
              child: _busy
                  ? SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(strokeWidth: 2.5, color: AppColors.onPrimary),
                    )
                  : Text(s.register),
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(s.haveAccount, style: TextStyle(color: AppColors.muted)),
                TextButton(onPressed: () => context.go('/login'), child: Text(s.login)),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
