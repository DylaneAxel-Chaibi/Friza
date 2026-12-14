import 'package:flutter/material.dart';

import '../l10n/app_l10n.dart';
import '../models/models.dart';
import '../theme.dart';

class ReviewFeed extends StatelessWidget {
  const ReviewFeed({super.key, required this.reviews});

  final List<Review> reviews;

  @override
  Widget build(BuildContext context) {
    if (reviews.isEmpty) {
      return Center(
        child: Text(context.tr('empty_reviews'), style: const TextStyle(color: C.muted)),
      );
    }
    final average = reviews.fold<int>(0, (sum, review) => sum + review.stars) /
        reviews.length;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Row(children: [
            const Icon(Icons.star, color: Color(0xFFF5A623)),
            const SizedBox(width: 6),
            Text(
              context.tr('reviews_summary', {
                'rating': average.toStringAsFixed(1),
                'count': '${reviews.length}',
              }),
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ]),
        ),
        for (final review in reviews)
          Container(
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Theme.of(context).cardColor,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Expanded(
                  child: Text(review.author, style: const TextStyle(fontWeight: FontWeight.w800)),
                ),
                for (var star = 1; star <= 5; star++)
                  Icon(
                    star <= review.stars ? Icons.star : Icons.star_border,
                    size: 16,
                    color: const Color(0xFFF5A623),
                  ),
              ]),
              if (review.listingTitle.isNotEmpty) ...[
                const SizedBox(height: 4),
                Text(review.listingTitle, style: const TextStyle(color: C.coral, fontSize: 12, fontWeight: FontWeight.w600)),
              ],
              if (review.text.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(review.text),
              ],
              if (review.when.isNotEmpty) ...[
                const SizedBox(height: 8),
                Align(
                  alignment: Alignment.centerRight,
                  child: Text(review.when, style: const TextStyle(color: C.muted, fontSize: 11)),
                ),
              ],
            ]),
          ),
      ],
    );
  }
}
