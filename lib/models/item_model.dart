
import 'review_model.dart';

class ItemModel {
  final int id;
  final String title;
  final String category;
  final int releaseYear;
  final String? posterUrl;
  final double averageRating;
  final bool isFavorite;

  // Informações adicionais da tela de detalhes
  final String? synopsis;
  final List<ReviewModel> reviews;

  ItemModel({
    required this.id,
    required this.title,
    required this.category,
    required this.releaseYear,
    this.posterUrl,
    required this.averageRating,
    required this.isFavorite,
    this.synopsis,
    this.reviews = const [],
  });

  factory ItemModel.fromJson(Map<String, dynamic> json) {
    return ItemModel(
      id: (json['id'] as num).toInt(),
      title: json['title'] as String,
      category: json['category'] as String,
      releaseYear: (json['release_year'] as num).toInt(),
      posterUrl: json['poster_url'] as String?,
      averageRating: (json['average_rating'] as num).toDouble(),
      isFavorite: json['is_favorite'] as bool? ?? false,
      synopsis: json['synopsis'] as String?,
      reviews: (json['reviews'] as List<dynamic>? ?? [])
          .map((review) => ReviewModel.fromJson(
                Map<String, dynamic>.from(review as Map),
              ))
          .toList(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'category': category,
      'release_year': releaseYear,
      'poster_url': posterUrl,
      'average_rating': averageRating,
      'is_favorite': isFavorite,
      'synopsis': synopsis,
      'reviews': reviews.map((review) => review.toJson()).toList(),
    };
  }

  // Cria uma cópia atualizando apenas o favorito
  ItemModel copyWith({
    bool? isFavorite,
    List<ReviewModel>? reviews,
  }) {
    return ItemModel(
      id: id,
      title: title,
      category: category,
      releaseYear: releaseYear,
      posterUrl: posterUrl,
      averageRating: averageRating,
      isFavorite: isFavorite ?? this.isFavorite,
      synopsis: synopsis,
      reviews: reviews ?? this.reviews,
    );
  }
}
