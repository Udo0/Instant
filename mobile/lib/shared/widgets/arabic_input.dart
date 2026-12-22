import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../../core/utils.dart';

/// Converts Arabic-keyboard digits (٠١٢…) to 0-9 as the user types, so number
/// fields, card numbers and phone numbers accept them. Put it **before**
/// `FilteringTextInputFormatter.digitsOnly`.
class ArabicDigitsFormatter extends TextInputFormatter {
  const ArabicDigitsFormatter();

  @override
  TextEditingValue formatEditUpdate(TextEditingValue oldValue, TextEditingValue newValue) {
    final text = toLatinDigits(newValue.text);
    if (text == newValue.text) return newValue;
    // Each Arabic digit maps to exactly one Latin digit, so offsets stay valid.
    return newValue.copyWith(text: text);
  }
}

/// Rebuilds [builder] with the direction of what the user is typing: Arabic
/// text right-to-left, Latin text left-to-right, whatever the app language.
class AutoDirection extends StatelessWidget {
  const AutoDirection({super.key, required this.controller, required this.builder});

  final TextEditingController controller;
  final Widget Function(BuildContext context, TextDirection? direction) builder;

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<TextEditingValue>(
        valueListenable: controller,
        builder: (context, value, _) => builder(context, detectTextDirection(value.text)),
      );
}
