// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'models.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

Review _$ReviewFromJson(Map<String, dynamic> json) => Review(
  id: json['id'] as String?,
  owner: json['owner'] as String?,
  text: json['text'] as String,
  rating: (json['rating'] as num).toInt(),
  likeCount: (json['like_count'] as num?)?.toInt(),
  dislikeCount: (json['dislike_count'] as num?)?.toInt(),
  isLiked: json['is_liked'] as bool?,
  isDisliked: json['is_disliked'] as bool?,
  isDeletable: json['is_deletable'] as bool?,
  isOwner: json['is_owner'] as bool?,
);

Map<String, dynamic> _$ReviewToJson(Review instance) => <String, dynamic>{
  'owner': instance.owner,
  'text': instance.text,
  'rating': instance.rating,
  'like_count': instance.likeCount,
  'dislike_count': instance.dislikeCount,
  'is_liked': instance.isLiked,
  'is_disliked': instance.isDisliked,
  'is_deletable': instance.isDeletable,
  'is_owner': instance.isOwner,
};
