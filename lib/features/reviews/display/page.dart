import 'package:ecolove/features/auth/data/auth_service.dart';
import 'package:ecolove/features/auth/pages/login_page.dart';
import 'package:ecolove/features/reviews/display/widgets.dart';
import 'package:ecolove/features/reviews/utils/api_client.dart';
import 'package:ecolove/features/reviews/utils/models.dart';
import 'package:flutter/material.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';

class ReviewSection extends StatefulWidget {
  final String itemId;

  const ReviewSection(this.itemId, {super.key});

  @override
  State<StatefulWidget> createState() => _ReviewSectionState();
}

class _ReviewSectionState extends State<ReviewSection> {
  late Future<List<Review>> _future;

  @override
  void initState() {
    super.initState();
    _future = ReviewApiClient.list(itemId: widget.itemId);
  }

  Future<void> _reload() async {
    final future = ReviewApiClient.list(itemId: widget.itemId);
    if (!mounted) return;
    setState(() {
      _future = future;
    });
    await future;
  }

  Future<void> _openAddReviewDialog() async {
    final cookieLoggedIn = context.read<CookieRequest>().loggedIn;
    final tokenLoggedIn = await AuthService.isLoggedIn();
    if (!mounted) return;

    if (!cookieLoggedIn && !tokenLoggedIn) {
      await Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const LoginPage()),
      );
      if (mounted) await _reload();
      return;
    }

    await showDialog<void>(
      context: context,
      builder: (_) => Dialog(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: ReviewForm(
            itemId: widget.itemId,
            onSubmit: _reload,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<Review>>(
      future: _future,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Padding(
            padding: EdgeInsets.symmetric(vertical: 20),
            child: Center(child: CircularProgressIndicator()),
          );
        }
        if (snapshot.hasError) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    snapshot.error.toString(),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 12),
                  ElevatedButton.icon(
                    onPressed: _reload,
                    icon: const Icon(Icons.refresh),
                    label: const Text('Retry'),
                  ),
                ],
              ),
            ),
          );
        }

        final reviews = snapshot.data ?? const <Review>[];
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Reviews (${reviews.length})',
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF1F2A1E),
                    ),
                  ),
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF3A7233),
                      foregroundColor: Colors.white,
                    ),
                    onPressed: _openAddReviewDialog,
                    icon: const Icon(Icons.rate_review_outlined, size: 18),
                    label: const Text('Add Review'),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              if (reviews.isEmpty)
                const Padding(
                  padding: EdgeInsets.all(16),
                  child: Center(
                    child: Text('No reviews yet. Be the first to review!'),
                  ),
                )
              else
                ...reviews.map(
                  (review) => Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: ReviewBubble(
                      review,
                      itemId: widget.itemId,
                      onChanged: _reload,
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}
