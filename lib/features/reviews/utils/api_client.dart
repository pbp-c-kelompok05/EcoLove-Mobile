import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:ecolove/config.dart';
import 'package:ecolove/features/reviews/utils/models.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';

class ReviewApiClient {
  const ReviewApiClient(this._context, {this.baseUrl = apiBaseUrl});

  final String baseUrl;
  final BuildContext _context;

  Future<dynamic> _act(String method, String url, dynamic data) async {
    final CookieRequest cookieRequest = Provider.of<CookieRequest>(_context, listen: false);
    switch (method) {
      //case "DELETE": return cookieRequest.post;
      case "GET": return await cookieRequest.get(url);
      /*
      case "HEAD": return _client.head;
      case "PATCH": return _client.patch;*/
      case "POST": return await cookieRequest.post(url, data);/*
      case "PUT": return _client.put;
      */
      default: throw Exception();
    }
  }

  Future<List<Review>> list({
    required String itemId,
    String method = "GET",
    Review? review
  }) async {
    final response = await _act(
      method,
      '$baseUrl/reviews/reviews/$itemId/list/',
      review != null ? jsonEncode(review.toJson()) : {}
    ) as List<dynamic>;
    return response
        .map((item) => Review.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  Future<Review> detail({
    required Review review,
    String method = "GET"
  }) async {
    final response = await _act(
      method,
      '$baseUrl/reviews/reviews/${review.id}/list/',
      {}
    );

    return Review.fromJson(response as Map<String, dynamic>);
  }

  Future<Review> like(Review review) async {
    final response = await _act(
      "POST",
      '$baseUrl/reviews/reviews/${review.id}/like/',
      {}
    );

    return Review.fromJson(response as Map<String, dynamic>);
  }

  Future<Review> dislike(Review review) async {
    final response = await _act(
      "POST",
      '$baseUrl/reviews/reviews/${review.id}/dislike/',
      {}
    );
    return Review.fromJson(response as Map<String, dynamic>);
  }
}