import 'dart:async';

import 'package:catalogo_comunitario/core/services/api_service.dart';
import 'package:catalogo_comunitario/core/services/favorites_cache_service.dart';
import 'package:catalogo_comunitario/core/services/storage_service.dart';
import 'package:catalogo_comunitario/models/item_model.dart';
import 'package:catalogo_comunitario/models/pagination_model.dart';
import 'package:catalogo_comunitario/providers/item_provider.dart';
import 'package:catalogo_comunitario/repositories/item_repository.dart';
import 'package:flutter_test/flutter_test.dart';

class FakeItemRepository extends ItemRepository {
  FakeItemRepository()
      : super(
          apiService: ApiService(storage: StorageService()),
          cacheService: FavoritesCacheService(),
        );

  final List<Completer<PaginationModel>> pendingRequests = [];
  final List<String?> searches = [];

  @override
  Future<PaginationModel> getItems({
    int page = 1,
    int limit = 10,
    String? search,
    String? category,
  }) {
    final completer = Completer<PaginationModel>();
    pendingRequests.add(completer);
    searches.add(search);
    return completer.future;
  }
}

ItemModel makeItem(int id, String title) {
  return ItemModel(
    id: id,
    title: title,
    category: 'Drama',
    releaseYear: 2024,
    posterUrl: null,
    averageRating: 4.5,
    isFavorite: false,
  );
}

PaginationModel makePage({
  required List<ItemModel> items,
  required int currentPage,
  required int lastPage,
}) {
  return PaginationModel(
    data: items,
    meta: PaginationMeta(
      currentPage: currentPage,
      lastPage: lastPage,
      total: 2,
    ),
  );
}

void main() {
  late FakeItemRepository repository;
  late ItemProvider provider;

  setUp(() {
    repository = FakeItemRepository();
    provider = ItemProvider(repository: repository);
  });

  test('descarta resposta antiga quando a busca muda durante o carregamento', () async {
    final oldRequest = provider.loadItems();
    expect(repository.pendingRequests, hasLength(1));

    final newRequest = provider.setSearch('Nova busca');
    expect(repository.pendingRequests, hasLength(2));
    expect(repository.searches.last, 'Nova busca');

    repository.pendingRequests[1].complete(
      makePage(
        items: [makeItem(2, 'Resultado novo')],
        currentPage: 1,
        lastPage: 1,
      ),
    );
    await newRequest;

    repository.pendingRequests[0].complete(
      makePage(
        items: [makeItem(1, 'Resultado antigo')],
        currentPage: 1,
        lastPage: 1,
      ),
    );
    await oldRequest;

    expect(provider.items, hasLength(1));
    expect(provider.items.single.title, 'Resultado novo');
    expect(provider.isLoading, isFalse);
  });

  test('carrega a próxima página e acumula os itens', () async {
    final firstPage = provider.loadItems();
    repository.pendingRequests[0].complete(
      makePage(
        items: [makeItem(1, 'Primeiro')],
        currentPage: 1,
        lastPage: 2,
      ),
    );
    await firstPage;

    final secondPage = provider.loadMore();
    expect(repository.pendingRequests, hasLength(2));
    repository.pendingRequests[1].complete(
      makePage(
        items: [makeItem(2, 'Segundo')],
        currentPage: 2,
        lastPage: 2,
      ),
    );
    await secondPage;

    expect(provider.items.map((item) => item.title), ['Primeiro', 'Segundo']);
    expect(provider.hasMore, isFalse);
  });
}
