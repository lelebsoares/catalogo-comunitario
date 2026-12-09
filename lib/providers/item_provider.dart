
import 'package:flutter/material.dart';

import '../models/item_model.dart';
import '../repositories/item_repository.dart';

class ItemProvider extends ChangeNotifier {
  final ItemRepository repository;

  ItemProvider({required this.repository});

  List<ItemModel> _items = [];

  int _currentPage = 1;
  int _lastPage = 1;
  int _total = 0;

  String _search = '';
  String? _category;
  final List<String> _categories = [];

  bool _isLoading = false;
  bool _isLoadingMore = false;
  String? _errorMessage;

  List<ItemModel> get items => _items;
  int get total => _total;
  String get search => _search;
  String? get category => _category;
  List<String> get categories => List.unmodifiable(_categories);

  bool get isLoading => _isLoading;
  bool get isLoadingMore => _isLoadingMore;
  String? get errorMessage => _errorMessage;

  bool get hasMore => _currentPage < _lastPage;

  // Identifica a consulta mais recente. Respostas antigas são ignoradas quando
  // o usuário altera a busca ou o filtro enquanto uma requisição está em andamento.
  int _requestVersion = 0;

  Future<void> loadItems({bool refresh = false}) async {
    if (!refresh && (_isLoading || _isLoadingMore)) return;

    if (refresh) {
      _requestVersion++;
      _currentPage = 1;
      _lastPage = 1;
      _total = 0;
      _items = [];
      _isLoadingMore = false;
    }

    final requestVersion = _requestVersion;
    final requestedSearch = _search;
    final requestedCategory = _category;

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final result = await repository.getItems(
        page: 1,
        search: requestedSearch,
        category: requestedCategory,
      );

      if (requestVersion != _requestVersion) return;

      _items = result.data;
      _currentPage = result.meta.currentPage;
      _lastPage = result.meta.lastPage;
      _total = result.meta.total;
      if (requestedCategory == null) {
        _mergeCategories(result.data);
      }
    } catch (_) {
      if (requestVersion == _requestVersion) {
        _errorMessage = 'Não foi possível carregar o catálogo.';
      }
    } finally {
      if (requestVersion == _requestVersion) {
        _isLoading = false;
        notifyListeners();
      }
    }
  }

  Future<void> loadMore() async {
    if (_isLoading || _isLoadingMore || !hasMore) return;

    final requestVersion = _requestVersion;
    final nextPage = _currentPage + 1;
    final requestedSearch = _search;
    final requestedCategory = _category;

    _isLoadingMore = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final result = await repository.getItems(
        page: nextPage,
        search: requestedSearch,
        category: requestedCategory,
      );

      if (requestVersion != _requestVersion) return;

      _items.addAll(result.data);
      _currentPage = result.meta.currentPage;
      _lastPage = result.meta.lastPage;
      _total = result.meta.total;
      if (requestedCategory == null) {
        _mergeCategories(result.data);
      }
    } catch (_) {
      if (requestVersion == _requestVersion) {
        _errorMessage = 'Não foi possível carregar mais itens.';
      }
    } finally {
      if (requestVersion == _requestVersion) {
        _isLoadingMore = false;
        notifyListeners();
      }
    }
  }

  void _mergeCategories(List<ItemModel> items) {
    for (final item in items) {
      final value = item.category.trim();
      if (value.isNotEmpty && !_categories.contains(value)) {
        _categories.add(value);
      }
    }
    _categories.sort();
  }

  Future<void> setSearch(String value) async {
    _search = value;
    await loadItems(refresh: true);
  }

  Future<void> setCategory(String? value) async {
    _category = value;
    await loadItems(refresh: true);
  }

  Future<void> clearFilters() async {
    _search = '';
    _category = null;
    await loadItems(refresh: true);
  }

  Future<void> refresh() async {
    await loadItems(refresh: true);
  }
}
