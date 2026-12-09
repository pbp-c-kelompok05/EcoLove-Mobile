// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'models.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

Review _$ReviewFromJson(Map<String, dynamic> json) => Review(
  json['id'] as String?,
  json['owner'] as String,
  json['text'] as String,
  (json['rating'] as num).toInt(),
  (json['like_count'] as num).toInt(),
  (json['dislike_count'] as num).toInt(),
  json['is_liked'] as bool,
  json['is_disliked'] as bool,
  json['is_deletable'] as bool,
  json['is_owner'] as bool,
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
