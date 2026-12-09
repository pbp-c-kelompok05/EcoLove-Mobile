import 'package:ecolove/features/auth/data/auth_service.dart';
import 'package:ecolove/features/auth/pages/login_page.dart';
import 'package:ecolove/features/reviews/utils/api_client.dart';
import 'package:ecolove/features/reviews/utils/models.dart';
import 'package:flutter/material.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';

class ReviewBubble extends StatefulWidget {
  final Review review;
  final String itemId;
  final Future<void> Function()? onChanged;

  const ReviewBubble(
    this.review, {
    this.itemId = '',
    this.onChanged,
    super.key,
  });

  @override
  State<ReviewBubble> createState() => _ReviewBubbleState();
}

class _ReviewBubbleState extends State<ReviewBubble> {
  late Review _review;
  bool _isBusy = false;

  @override
  void initState() {
    super.initState();
    _review = widget.review;
  }

  @override
  void didUpdateWidget(covariant ReviewBubble oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.review != widget.review) {
      _review = widget.review;
    }
  }

  Future<bool> _ensureAuthenticated() async {
    final cookieLoggedIn = context.read<CookieRequest>().loggedIn;
    final tokenLoggedIn = await AuthService.isLoggedIn();
    if (!mounted) return false;
    if (cookieLoggedIn || tokenLoggedIn) return true;

    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const LoginPage()),
    );
    return false;
  }

  Future<void> _toggleReaction({required bool isLike}) async {
    if (_isBusy) return;
    if (!await _ensureAuthenticated()) return;
    if (!mounted) return;

    setState(() => _isBusy = true);
    try {
      final updated = isLike
          ? await ReviewApiClient.like(_review)
          : await ReviewApiClient.dislike(_review);
      if (!mounted) return;
      setState(() => _review = updated);
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(content: Text('Reaction failed (${e.statusCode}).')),
        );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(content: Text('Unable to update reaction.')),
        );
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }

  Future<void> _openEditDialog() async {
    await showDialog<void>(
      context: context,
      builder: (_) => Dialog(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: ReviewForm(
            itemId: widget.itemId,
            review: _review,
            onSubmit: () async {
              if (widget.onChanged != null) {
                await widget.onChanged!();
              }
            },
          ),
        ),
      ),
    );
  }

  Future<void> _deleteReview() async {
    if (_isBusy) return;
    setState(() => _isBusy = true);
    try {
      await ReviewApiClient.delete(_review);
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(const SnackBar(content: Text('Review deleted.')));
      if (widget.onChanged != null) {
        await widget.onChanged!();
      }
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(content: Text('Delete failed (${e.statusCode}).')),
        );
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isLiked = _review.isLiked == true;
    final isDisliked = _review.isDisliked == true;
    final canEdit = _review.isOwner == true;
    final canDelete = _review.isDeletable == true || _review.isOwner == true;

    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: Colors.grey.shade200),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    '${_review.owner ?? "User"} ⭐(${_review.rating})',
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                ),
                if (canEdit)
                  IconButton(
                    icon: const Icon(Icons.edit_outlined, size: 18),
                    tooltip: 'Edit review',
                    onPressed: _isBusy ? null : _openEditDialog,
                  ),
                if (canDelete)
                  IconButton(
                    icon: const Icon(
                      Icons.delete_outline,
                      size: 18,
                      color: Colors.red,
                    ),
                    tooltip: 'Delete review',
                    onPressed: _isBusy ? null : _deleteReview,
                  ),
              ],
            ),
            const SizedBox(height: 4),
            Text(_review.text),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                Material(
                  color: isLiked
                      ? Colors.green.shade100
                      : const Color.fromRGBO(236, 236, 236, 1),
                  borderRadius: BorderRadius.circular(6),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(6),
                    onTap: _isBusy ? null : () => _toggleReaction(isLike: true),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      child: Text('👍 ${_review.likeCount ?? 0}'),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Material(
                  color: isDisliked
                      ? Colors.red.shade100
                      : const Color.fromRGBO(236, 236, 236, 1),
                  borderRadius: BorderRadius.circular(6),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(6),
                    onTap: _isBusy
                        ? null
                        : () => _toggleReaction(isLike: false),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      child: Text('👎 ${_review.dislikeCount ?? 0}'),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class ReviewForm extends StatefulWidget {
  final String itemId;
  final Review? review;
  final Future<void> Function() onSubmit;

  const ReviewForm({
    required this.itemId,
    this.review,
    required this.onSubmit,
    super.key,
  });

  @override
  State<StatefulWidget> createState() => _ReviewFormState();
}

class _ReviewFormState extends State<ReviewForm> {
  final _formKey = GlobalKey<FormState>();

  Review? get _review => widget.review;

  late String? _text = _review?.text;
  late int? _rating = _review?.rating;
  late final String _itemId = widget.itemId;
  bool _isSubmitting = false;

  Future<void> _submit() async {
    if (_isSubmitting || !mounted || !_formKey.currentState!.validate()) {
      return;
    }

    setState(() => _isSubmitting = true);
    try {
      if (_review == null) {
        await ReviewApiClient.create(
          itemId: _itemId,
          review: Review(text: _text!.trim(), rating: _rating!),
        );
        if (!mounted) return;
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(const SnackBar(content: Text('You gave a review!')));
      } else {
        await ReviewApiClient.detail(
          review: Review(
            id: _review!.id,
            text: _text!.trim(),
            rating: _rating!,
          ),
          method: 'PATCH',
        );
        if (!mounted) return;
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            const SnackBar(
              content: Text('Your review has been successfully edited!'),
            ),
          );
      }

      await widget.onSubmit();
      if (mounted) {
        Navigator.pop(context);
      }
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(content: Text('${e.statusCode}: ${e.message}')),
        );
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Form(
      key: _formKey,
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.all(8.0),
              child: Text(
                _review == null ? 'Add Review' : 'Edit Review',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(8.0),
              child: DropdownButtonFormField<String>(
                decoration: InputDecoration(
                  labelText: 'Rating',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(5.0),
                  ),
                ),
                initialValue: _rating?.toString() ?? 'Choose rating!',
                items: <String>[
                  if (_rating == null) 'Choose rating!',
                  '5',
                  '4',
                  '3',
                  '2',
                  '1',
                ]
                    .map(
                      (category) => DropdownMenuItem(
                        value: category,
                        child: Text(category),
                      ),
                    )
                    .toList(),
                onChanged: (String? newValue) {
                  setState(() {
                    _rating = newValue == null ? null : int.tryParse(newValue);
                  });
                },
                validator: (String? value) {
                  if (value == null || int.tryParse(value) == null) {
                    return 'Rating must be chosen!';
                  }
                  return null;
                },
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(8.0),
              child: TextFormField(
                initialValue: _text ?? '',
                maxLines: 5,
                decoration: InputDecoration(
                  hintText: 'Insert your review here!',
                  labelText: 'Text',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(5.0),
                  ),
                ),
                onChanged: (String value) {
                  setState(() {
                    _text = value;
                  });
                },
                validator: (String? value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Your review cannot be empty!';
                  }
                  return null;
                },
              ),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Padding(
                  padding: const EdgeInsets.all(8.0),
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.green,
                      foregroundColor: Colors.white,
                    ),
                    onPressed: _isSubmitting ? null : _submit,
                    child: const Text('Save'),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(8.0),
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.grey,
                      foregroundColor: Colors.white,
                    ),
                    onPressed: _isSubmitting
                        ? null
                        : () => Navigator.pop(context),
                    child: const Text('Cancel'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
