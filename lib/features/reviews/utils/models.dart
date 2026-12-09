import 'package:json_annotation/json_annotation.dart';

part 'models.g.dart';

@JsonSerializable(fieldRename: FieldRename.snake)
class Review {
  @JsonKey(includeToJson: false)
  final String? id;
  final String? owner;
  final String text;
  final int rating;
  final int? likeCount;
  final int? dislikeCount;
  final bool? isLiked;
  final bool? isDisliked;
  final bool? isDeletable;
  final bool? isOwner;

  const Review({
    this.id, this.owner,
    required this.text, required this.rating,
    this.likeCount, this.dislikeCount,
    this.isLiked, this.isDisliked,
    this.isDeletable, this.isOwner
  });

  factory Review.fromJson(Map<String, dynamic> json) => _$ReviewFromJson(json);
  Map<String, dynamic> toJson() => _$ReviewToJson(this);
}