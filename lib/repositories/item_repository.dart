
import '../core/constants/api_constants.dart';
import '../core/services/api_service.dart';
import '../models/item_model.dart';
import '../models/pagination_model.dart';
import 'package:dio/dio.dart';
import '../core/services/favorites_cache_service.dart';

class ItemRepository {
  final ApiService apiService;
  final FavoritesCacheService cacheService;

  ItemRepository({
    required this.apiService,
    required this.cacheService,
  });

  Future<PaginationModel> getItems({
    int page = 1,
    int limit = 10,
    String? search,
    String? category,
  }) async {
    final response = await apiService.get(
      ApiConstants.items,
      queryParameters: {
        'page': page,
        'limit': limit,
        if (search != null && search.trim().isNotEmpty)
          'search': search.trim(),
        if (category != null && category.isNotEmpty)
          'category': category,
      },
    );

    return PaginationModel.fromJson(
      Map<String, dynamic>.from(response.data),
    );
  }

  Future<ItemModel> getItemById(int id) async {
    final response = await apiService.get(
      '${ApiConstants.items}/$id',
    );

    return ItemModel.fromJson(
      Map<String, dynamic>.from(response.data),
    );
  }

  // Busca a lista de favoritos do usuário autenticado.
  Future<List<ItemModel>> getFavorites() async {
      try {
        final response = await apiService.get(
          ApiConstants.favorites,
        );

        final List<dynamic> data = response.data as List<dynamic>;

        final favorites = data
            .map(
              (item) => ItemModel.fromJson(
                Map<String, dynamic>.from(item as Map),
              ),
            )
            .toList();

        // Atualiza o cache sempre que a API responder.
        await cacheService.saveFavorites(favorites);

        return favorites;
      } on DioException catch (error) {
        final isConnectionError =
            error.type == DioExceptionType.connectionError ||
            error.type == DioExceptionType.connectionTimeout ||
            error.type == DioExceptionType.receiveTimeout;

        if (isConnectionError) {
          final cachedFavorites =
              await cacheService.getCachedFavorites();

          if (cachedFavorites != null) {
            return cachedFavorites;
          }
        }
        rethrow;
      }
    }

  Future<void> addFavorite(int id) async {
    await apiService.post('${ApiConstants.favorites}/$id');

    // Atualiza o cache com a lista mais recente da API.
    try {
      await getFavorites();
    } catch (_) {
      // A inclusão já foi confirmada pela API.
    }
  }

  Future<void> removeFavorite(int id) async {
    await apiService.delete('${ApiConstants.favorites}/$id');

    // Atualiza também a cópia local.
    await cacheService.removeFavorite(id);
  }

  Future<void> submitReview({
    required int itemId,
    required int rating,
    required String comment,
  }) async {
    await apiService.post(
      '${ApiConstants.items}/$itemId/reviews',
      data: {
        'rating': rating,
        'comment': comment,
      },
    );
  }
}
