import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/l10n/strings.dart';
import '../../core/theme.dart';
import '../../core/utils.dart';
import '../../data/models/booking.dart';
import '../../data/models/review.dart';
import '../../data/providers.dart';
import 'arabic_input.dart';

/// Bottom sheet to rate a completed visit: 1–5 stars + optional comment.
Future<void> showReviewSheet(BuildContext context, Booking booking) =>
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (_) => _ReviewSheet(booking: booking),
    );

class _ReviewSheet extends ConsumerStatefulWidget {
  const _ReviewSheet({required this.booking});

  final Booking booking;

  @override
  ConsumerState<_ReviewSheet> createState() => _ReviewSheetState();
}

class _ReviewSheetState extends ConsumerState<_ReviewSheet> {
  int _stars = 0;
  bool _busy = false;
  final _comment = TextEditingController();

  @override
  void dispose() {
    _comment.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final s = S.of(context);
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _busy = true);
    try {
      await ref.read(reviewRepoProvider).addReview(
            booking: widget.booking,
            rating: _stars,
            comment: _comment.text,
          );
      if (!mounted) return;
      Navigator.pop(context);
      messenger.showSnackBar(SnackBar(content: Text(s.thanksReview)));
    } catch (_) {
      messenger.showSnackBar(SnackBar(content: Text(s.authError(''))));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final b = widget.booking;
    return Padding(
      padding: EdgeInsets.fromLTRB(
          20, 12, 20, 20 + MediaQuery.viewInsetsOf(context).bottom),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.line,
                borderRadius: BorderRadius.circular(4),
              ),
            ),
            const SizedBox(height: 18),
            Text(s.howWasIt,
                style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
            const SizedBox(height: 4),
            Text('${b.venueNameIn(s.ar)} · ${fmtDate(b.date, s.lang)}',
                style: TextStyle(color: AppColors.muted)),
            const SizedBox(height: 16),
            StarPicker(
              value: _stars,
              onChanged: _busy ? null : (v) => setState(() => _stars = v),
            ),
            const SizedBox(height: 6),
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 150),
              child: Text(
                _stars == 0 ? s.pickStars : s.starsLabel(_stars),
                key: ValueKey(_stars),
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  color: _stars == 0 ? AppColors.muted : AppColors.bolt,
                ),
              ),
            ),
            const SizedBox(height: 16),
            AutoDirection(
              controller: _comment,
              builder: (_, dir) => TextField(
                controller: _comment,
                textDirection: dir,
                maxLines: 3,
                maxLength: 300,
                enabled: !_busy,
                decoration: InputDecoration(hintText: s.reviewHint),
              ),
            ),
            const SizedBox(height: 8),
            FilledButton(
              onPressed: _stars == 0 || _busy ? null : _submit,
              child: _busy
                  ? SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(
                          strokeWidth: 2.5, color: AppColors.onPrimary),
                    )
                  : Text(s.submitReview),
            ),
          ],
        ),
      ),
    );
  }
}

/// Row of five tappable stars.
class StarPicker extends StatelessWidget {
  const StarPicker({super.key, required this.value, this.onChanged, this.size = 42});

  final int value;
  final ValueChanged<int>? onChanged;
  final double size;

  @override
  Widget build(BuildContext context) => Directionality(
        // Stars always fill left to right, like everywhere else.
        textDirection: TextDirection.ltr,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            for (var i = 1; i <= 5; i++)
              GestureDetector(
                onTap: onChanged == null
                    ? null
                    : () {
                        HapticFeedback.selectionClick();
                        onChanged!(i);
                      },
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: AnimatedScale(
                    scale: i == value ? 1.18 : 1,
                    duration: const Duration(milliseconds: 160),
                    child: Icon(
                      i <= value ? Icons.star_rounded : Icons.star_outline_rounded,
                      size: size,
                      color: i <= value ? AppColors.bolt : AppColors.muted,
                    ),
                  ),
                ),
              ),
          ],
        ),
      );
}

/// Small read-only stars, e.g. on a review card.
class StarRow extends StatelessWidget {
  const StarRow({super.key, required this.rating, this.size = 15});

  final int rating;
  final double size;

  @override
  Widget build(BuildContext context) => Directionality(
        textDirection: TextDirection.ltr,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var i = 1; i <= 5; i++)
              Icon(
                i <= rating ? Icons.star_rounded : Icons.star_outline_rounded,
                size: size,
                color: i <= rating ? AppColors.bolt : AppColors.line,
              ),
          ],
        ),
      );
}

/// One review: initial, name, stars, date and comment.
class ReviewCard extends StatelessWidget {
  const ReviewCard({super.key, required this.review});

  final Review review;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final r = review;
    final name = r.customerNameIn(s.ar);
    final comment = r.commentIn(s.ar);
    final initial = name.trim().isEmpty ? '?' : name.trim().characters.first;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 17,
                backgroundColor: AppColors.primarySoft,
                child: Text(initial,
                    style: TextStyle(color: AppColors.primary, fontWeight: FontWeight.w800)),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontWeight: FontWeight.w800)),
                    Text(fmtDate(r.createdAt, s.lang),
                        style: TextStyle(color: AppColors.muted, fontSize: 12)),
                  ],
                ),
              ),
              StarRow(rating: r.rating),
            ],
          ),
          if (comment.isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(comment, style: TextStyle(height: 1.5, color: AppColors.ink)),
          ],
        ],
      ),
    );
  }
}
