import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/l10n/strings.dart';
import '../../core/theme.dart';
import '../../core/utils.dart';
import '../../data/models/payment.dart';
import '../../shared/widgets/arabic_input.dart';

class PaymentFormController {
  PaymentMethod method = PaymentMethod.cash;

  final formKey = GlobalKey<FormState>();
  final cardNumber = TextEditingController();
  final cardHolder = TextEditingController();
  final cardExpiry = TextEditingController();
  final cardCvv = TextEditingController();
  final phone = TextEditingController();
  final instapay = TextEditingController();

  bool validate() => formKey.currentState?.validate() ?? true;

  PaymentDetails get details => PaymentDetails(
    cardNumber: cardNumber.text.replaceAll(RegExp(r'\s'), ''),
    cardHolder: cardHolder.text.trim(),
    cardExpiry: cardExpiry.text,
    cardCvv: cardCvv.text,
    phone: phone.text.trim(),
    instapayAddress: instapay.text.trim(),
  );

  void dispose() {
    cardNumber.dispose();
    cardHolder.dispose();
    cardExpiry.dispose();
    cardCvv.dispose();
    phone.dispose();
    instapay.dispose();
  }
}

class PaymentSection extends StatelessWidget {
  const PaymentSection({
    super.key,
    required this.controller,
    required this.amount,
    required this.onChanged,
  });

  final PaymentFormController controller;
  final num amount;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final c = controller;

    return Form(
      key: c.formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Text(
              s.paymentMethod,
              style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
            ),
          ),
          Card(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      s.amountDue,
                      style: TextStyle(
                        color: AppColors.muted,
                        fontSize: 14,
                      ),
                    ),
                  ),
                  Text(
                    fmtPrice(amount, s.ar),
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                      color: AppColors.primary,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 10),
          Card(
            child: Column(
              children: [
                for (var i = 0; i < PaymentMethod.values.length; i++) ...[
                  if (i > 0) const Divider(height: 1),
                  RadioListTile<PaymentMethod>(
                    value: PaymentMethod.values[i],
                    groupValue: c.method,
                    onChanged: (m) {
                      if (m == null) return;
                      c.method = m;
                      onChanged();
                    },
                    secondary: Icon(
                      PaymentMethod.values[i].icon,
                      color: AppColors.primary,
                    ),
                    title: Text(
                      PaymentMethod.values[i].label(s),
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    subtitle: Text(
                      PaymentMethod.values[i].subtitle(s),
                      style: const TextStyle(fontSize: 12.5),
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (c.method.isOnline) ...[
            const SizedBox(height: 14),
            switch (c.method) {
              PaymentMethod.card => _CardFields(controller: c, s: s),
              PaymentMethod.wallet => _WalletFields(controller: c, s: s),
              PaymentMethod.instapay => _InstapayFields(controller: c, s: s),
              PaymentMethod.cash => const SizedBox.shrink(),
            },
            if (kDebugMode) ...[
              const SizedBox(height: 10),
              _Note(icon: Icons.science_outlined, text: s.demoPaymentNote),
            ],
          ],
        ],
      ),
    );
  }
}

class _CardFields extends StatelessWidget {
  const _CardFields({required this.controller, required this.s});

  final PaymentFormController controller;
  final S s;

  @override
  Widget build(BuildContext context) {
    final c = controller;
    return Column(
      children: [
        TextFormField(
          controller: c.cardNumber,
          keyboardType: TextInputType.number,
          textDirection: TextDirection.ltr,
          autofillHints: const [AutofillHints.creditCardNumber],
          inputFormatters: [
            const ArabicDigitsFormatter(),
            FilteringTextInputFormatter.digitsOnly,
            LengthLimitingTextInputFormatter(16),
            _GroupedDigitsFormatter(),
          ],
          decoration: InputDecoration(
            labelText: s.cardNumber,
            hintText: '0000 0000 0000 0000',
            prefixIcon: const Icon(Icons.credit_card_rounded),
          ),
          validator: (v) => isValidCardNumber(v ?? '') ? null : s.invalidCard,
        ),
        const SizedBox(height: 12),
        TextFormField(
          controller: c.cardHolder,
          textCapitalization: TextCapitalization.characters,
          autofillHints: const [AutofillHints.creditCardName],
          decoration: InputDecoration(
            labelText: s.cardHolder,
            prefixIcon: const Icon(Icons.person_outline_rounded),
          ),
          validator: (v) => (v ?? '').trim().length >= 3 ? null : s.required,
        ),
        const SizedBox(height: 12),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: TextFormField(
                controller: c.cardExpiry,
                keyboardType: TextInputType.number,
                textDirection: TextDirection.ltr,
                autofillHints: const [AutofillHints.creditCardExpirationDate],
                inputFormatters: [
                  const ArabicDigitsFormatter(),
            FilteringTextInputFormatter.digitsOnly,
                  LengthLimitingTextInputFormatter(4),
                  _ExpiryFormatter(),
                ],
                decoration: InputDecoration(
                  labelText: s.cardExpiry,
                  hintText: 'MM/YY',
                ),
                validator: (v) =>
                    isValidExpiry(v ?? '') ? null : s.invalidExpiry,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: TextFormField(
                controller: c.cardCvv,
                keyboardType: TextInputType.number,
                textDirection: TextDirection.ltr,
                obscureText: true,
                autofillHints: const [AutofillHints.creditCardSecurityCode],
                inputFormatters: [
                  const ArabicDigitsFormatter(),
            FilteringTextInputFormatter.digitsOnly,
                  LengthLimitingTextInputFormatter(3),
                ],
                decoration: InputDecoration(labelText: s.cardCvv),
                validator: (v) => isValidCvv(v ?? '') ? null : s.invalidCvv,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        _Note(icon: Icons.lock_outline_rounded, text: s.cardNotSaved),
      ],
    );
  }
}

class _WalletFields extends StatelessWidget {
  const _WalletFields({required this.controller, required this.s});

  final PaymentFormController controller;
  final S s;

  @override
  Widget build(BuildContext context) => TextFormField(
    controller: controller.phone,
    keyboardType: TextInputType.phone,
    textDirection: TextDirection.ltr,
    autofillHints: const [AutofillHints.telephoneNumber],
    inputFormatters: [
      const ArabicDigitsFormatter(),
            FilteringTextInputFormatter.digitsOnly,
      LengthLimitingTextInputFormatter(11),
    ],
    decoration: InputDecoration(
      labelText: s.walletPhone,
      hintText: '01xxxxxxxxx',
      prefixIcon: const Icon(Icons.phone_android_rounded),
    ),
    validator: (v) =>
        isValidEgyptMobile((v ?? '').trim()) ? null : s.invalidPhone,
  );
}

class _InstapayFields extends StatelessWidget {
  const _InstapayFields({required this.controller, required this.s});

  final PaymentFormController controller;
  final S s;

  @override
  Widget build(BuildContext context) => TextFormField(
    controller: controller.instapay,
    keyboardType: TextInputType.emailAddress,
    textDirection: TextDirection.ltr,
    autocorrect: false,
    decoration: InputDecoration(
      labelText: s.instapayAddress,
      hintText: 'name@instapay',
      prefixIcon: const Icon(Icons.account_balance_rounded),
    ),
    validator: (v) =>
        isValidInstapayId((v ?? '').trim()) ? null : s.invalidInstapay,
  );
}

class _Note extends StatelessWidget {
  const _Note({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Icon(icon, size: 15, color: AppColors.muted),
      const SizedBox(width: 6),
      Expanded(
        child: Text(
          text,
          style: TextStyle(color: AppColors.muted, fontSize: 12.5),
        ),
      ),
    ],
  );
}

class _GroupedDigitsFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final digits = newValue.text;
    final b = StringBuffer();
    for (var i = 0; i < digits.length; i++) {
      if (i > 0 && i % 4 == 0) b.write(' ');
      b.write(digits[i]);
    }
    final text = b.toString();
    return TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }
}

class _ExpiryFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final d = newValue.text;
    final text = d.length > 2 ? '${d.substring(0, 2)}/${d.substring(2)}' : d;
    return TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }
}
