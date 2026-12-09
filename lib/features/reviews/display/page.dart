import 'package:ecolove/features/reviews/utils/api_client.dart';
import 'package:ecolove/features/reviews/utils/models.dart';
import 'package:flutter/material.dart';
import 'package:ecolove/features/reviews/display/widgets.dart';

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
    setState(() {
      _future = future;
    });
    await future;
  }
  
  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<Review>>(
      future: _future,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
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
                    style: TextStyle(inherit: false),
                  ),
                  const SizedBox(height: 12),
                  ElevatedButton.icon(
                    onPressed: _reload,
                    icon: const Icon(Icons.refresh),
                    label: const Text(
                      'Retry',
                      style: TextStyle(inherit: false),
                    ),
                  ),
                ],
              ),
            ),
          );
        }
        return Container(
          padding: const EdgeInsets.all(20),
          child: Column(
            children: snapshot.data != null && snapshot.data!.isNotEmpty
              ? <Widget>[
                  Align(
                    alignment: Alignment.bottomCenter,
                    child: Padding(
                      padding: const EdgeInsets.all(8.0),
                      child: ElevatedButton(
                        style: ButtonStyle(
                          backgroundColor:
                              WidgetStateProperty.all(Colors.green),
                        ),
                        onPressed: () => showDialog(
                          context: context,
                          builder: (context) => Dialog(
                            child: ReviewForm(
                              itemId: widget.itemId,
                              onSubmit: () => _reload(),
                            ),
                          )
                        ),
                        child: const Text(
                          "Add Review",
                          style: TextStyle(color: Colors.white),
                        ),
                      ),
                    ),
                  ),
                ] + snapshot.data!.map((review) => ReviewBubble(review)).toList()
              : [Center(
                  child: Padding(
                    padding: const .all(16),
                    child: Text(
                      "No review were given yet...",
                      style: TextStyle(inherit: false),
                    ),
                  ),
                ),],
          )
        );
      }
    );
  }
}