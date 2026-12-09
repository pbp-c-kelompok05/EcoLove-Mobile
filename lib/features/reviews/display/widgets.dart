import 'package:ecolove/features/auth/presentation/pages/login_page.dart';
import 'package:ecolove/features/reviews/utils/api_client.dart';
import 'package:flutter/material.dart';
import 'package:ecolove/features/reviews/utils/models.dart';
import 'package:http/http.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';

// ignore: must_be_immutable
class ReviewBubble extends StatefulWidget {
  Review review;

  ReviewBubble(this.review, {super.key});

  @override
  State<ReviewBubble> createState() => _ReviewBubbleState();

  Future<void> _like(BuildContext context) async {
    review = await Provider.of<ReviewApiClient>(context, listen: false)
      .like(review);
  }

  Future<void> _dislike(BuildContext context) async {
    review = await Provider.of<ReviewApiClient>(context, listen: false)
      .dislike(review);
  }
}

class _ReviewBubbleState extends State<ReviewBubble> {
  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(6),
      child: Container(
        padding: EdgeInsets.all(6),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text("${widget.review.owner} ⭐(${widget.review.rating})"),
            const SizedBox(height: 6),
            Text(widget.review.text),
            const SizedBox(height: 6),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                Material(
                  color: widget.review.isLiked!
                    ? Colors.green
                    : Color.fromRGBO(216, 216, 216, 1),
                  borderRadius: BorderRadius.circular(6),
                  child: InkWell(
                    hoverColor: Color.fromRGBO(0, 0, 0, 0.1),
                    onTap: () {
                      if (Provider.of<CookieRequest>(context, listen: false).loggedIn) {
                        ScaffoldMessenger.of(context)
                          ..hideCurrentSnackBar()
                          ..showSnackBar(
                            SnackBar(content: Text("Liked!"))
                        );
                        setState(() {
                          widget._like(context);
                        });
                      } else {
                        Navigator.push(
                          context, 
                          MaterialPageRoute(
                            builder: (context) => LoginPage(),
                          )
                        );
                      }
                    },
                    child: Container(
                      padding: EdgeInsets.all(6),
                      child: Text("👍 ${widget.review.likeCount}"),
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                Material(
                  color: widget.review.isDisliked!
                    ? Colors.red
                    : Color.fromRGBO(216, 216, 216, 1),
                  borderRadius: BorderRadius.circular(6),
                  child: InkWell(
                    hoverColor: Color.fromRGBO(0, 0, 0, 0.1),
                    onTap: () {
                      if (Provider.of<CookieRequest>(context, listen: false).loggedIn) {
                        ScaffoldMessenger.of(context)
                          ..hideCurrentSnackBar()
                          ..showSnackBar(
                            SnackBar(content: Text("Disliked!"))
                        );
                        setState(() {
                          widget._dislike(context);
                        });
                      } else {
                        Navigator.push(
                          context, 
                          MaterialPageRoute(
                            builder: (context) => LoginPage(),
                          )
                        );
                      }
                    },
                    child: Container(
                      padding: EdgeInsets.all(6),
                      child: Text("👎 ${widget.review.dislikeCount}"),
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
  final BuildContext parentContext;
  final Review? review;
  final Function onSubmit;

  const ReviewForm(
    this.parentContext,
    {this.review, 
    required this.onSubmit, 
    super.key}
  );

  @override
  State<StatefulWidget> createState() => _ReviewFormState();
}

class _ReviewFormState extends State<ReviewForm> {
  final _formKey = GlobalKey<FormState>();

  Review? get _review => widget.review;

  late String? _text = _review?.text;
  late int? _rating = _review?.rating;
  late final ReviewApiClient _apiClient = widget.parentContext.watch<ReviewApiClient>();
  late final String _itemId = widget.parentContext.watch<String>();

  @override
  Widget build(BuildContext context) {
    void submit() async {
      if (
        //_apiClient.loggedIn &&
        context.mounted &&
        _formKey.currentState!.validate()
      ) {
        try {
          if (_review == null) {
            await _apiClient.list(
                itemId: _itemId,
                method: "POST",
                review: Review(
                  text: _text!,
                  rating: _rating!
                )
              );
            if (!context.mounted) return;
            ScaffoldMessenger.of(context)
              ..hideCurrentSnackBar()
              ..showSnackBar(
                SnackBar(content: Text("You gave a review!"))
            );
          } else {
            await _apiClient.list(
                itemId: _itemId,
                method: "PATCH",
                review: Review(
                  text: _text!,
                  rating: _rating!
                )
              );
            if (!context.mounted) return;
            ScaffoldMessenger.of(context)
              ..hideCurrentSnackBar()
              ..showSnackBar(
                SnackBar(content: Text("Your review has been successfully edited!"))
            );
          }
          widget.onSubmit();
        } on ClientException catch (e) {
          if (!context.mounted) return;
          ScaffoldMessenger.of(context)
            ..hideCurrentSnackBar()
            ..showSnackBar(
              SnackBar(content: Text(e.toString()))
            );
        } finally {
          Navigator.pop(context);
          _formKey.currentState!.reset();
        }
      }
    }
    return Form(
      key: _formKey,
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // === Rating ===
            Padding(
              padding: const EdgeInsets.all(8.0),
              child: Text(
                _review == null ? "Add Review" : "Edit Review",
                textAlign: TextAlign.center,
                style: TextStyle(
                  inherit: false,
                  fontSize: 12
                ),
              ),
            ),
            // === Rating ===
            Padding(
              padding: const EdgeInsets.all(8.0),
              child: DropdownButtonFormField<String>(
                decoration: InputDecoration(
                  labelText: "Rating",
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(5.0),
                  ),
                ),
                initialValue: _rating?.toString() ?? "Choose rating!",
                items: <String>[if (_rating == null) "Choose rating!", "5", "4", "3", "2", "1"]
                  .map((category) => DropdownMenuItem(
                        value: category,
                        child: Text(category),
                      ))
                  .toList(),
                onChanged: (String? newValue) {
                  setState(() {
                    _rating = int.parse(newValue!);
                  });
                },
                validator: (String? value) {
                  if (value == null && int.tryParse(value!) == null) {
                    return "Rating must be chosen!";
                  }
                  return null;
                },
              ),
            ),

            // === Text ===
            Padding(
              padding: const EdgeInsets.all(8.0),
              child: TextFormField(
                maxLines: 5,
                decoration: InputDecoration(
                  hintText: "Insert your review here!",
                  labelText: "Text",
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(5.0),
                  ),
                ),
                onChanged: (String? value) {
                  setState(() {
                    _text = value!;
                  });
                },
                validator: (String? value) {
                  if (value == null || value.trim().isEmpty) {
                    return "Your review cannot be empty!";
                  }
                  return null;
                },
              ),
            ),
            
            Row(
              mainAxisAlignment: .center,
              children: [
                // === Save Button ===
                Padding(
                  padding: const EdgeInsets.all(8.0),
                  child: ElevatedButton(
                    style: ButtonStyle(
                      backgroundColor:
                          WidgetStateProperty.all(Colors.green),
                    ),
                    onPressed: submit,
                    child: const Text(
                      "Save",
                      style: TextStyle(color: Colors.white),
                    ),
                  ),
                ),

                // === Cancel Button ===
                Padding(
                  padding: const EdgeInsets.all(8.0),
                  child: ElevatedButton(
                    style: ButtonStyle(
                      backgroundColor:
                          WidgetStateProperty.all(Colors.grey),
                    ),
                    onPressed: () => Navigator.pop(context),
                    child: const Text(
                      "Cancel",
                      style: TextStyle(color: Colors.white),
                    ),
                  ),
                ),
              ]
            ),
          ]
        )
      )
    );
  }
}