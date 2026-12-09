import 'package:ecolove/features/auth/presentation/pages/login_page.dart';
import 'package:ecolove/features/reviews/utils/api_client.dart';
import 'package:flutter/material.dart';
import 'package:ecolove/features/reviews/utils/models.dart';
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
                  color: widget.review.isLiked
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
                  color: widget.review.isDisliked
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