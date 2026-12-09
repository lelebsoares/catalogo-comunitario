
import 'dart:async';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'favorites_screen.dart';
import 'item_detail_screen.dart';
import '../core/theme/app_theme.dart';
import '../models/item_model.dart';
import '../providers/auth_provider.dart';
import '../providers/item_provider.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final TextEditingController _searchController =
      TextEditingController();

  final ScrollController _scrollController = ScrollController();

  Timer? _debounce;
  int _selectedIndex = 0;

  @override
  void initState() {
    super.initState();

    _scrollController.addListener(_onScroll);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        context.read<ItemProvider>().loadItems();
      }
    });
  }

  void _onScroll() {
    if (!_scrollController.hasClients) return;

    if (_scrollController.position.extentAfter < 300) {
      context.read<ItemProvider>().loadMore();
    }
  }

  void _onSearchChanged(String value) {
    _debounce?.cancel();

    _debounce = Timer(
      const Duration(milliseconds: 500),
      () {
        if (mounted) {
          context.read<ItemProvider>().setSearch(value);
        }
      },
    );
  }

  Future<void> _logout() async {
    await context.read<AuthProvider>().logout();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
          title: _selectedIndex == 0
          ? const Row(
              children: [
                Icon(
                  Icons.movie_filter_rounded,
                  color: AppTheme.primary,
                ),
                SizedBox(width: 10),
                Text(
                  'Catálogo Comunitário',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
              ],
            )
          : const Text(
              'Meus favoritos',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
        actions: [
          IconButton(
            tooltip: 'Sair',
            onPressed: _logout,
            icon: const Icon(Icons.logout),
          ),
        ],
      ),
        body: SafeArea(
          child: _selectedIndex == 0
              ? Column(
                  children: [
                    _buildHeader(),
                    _buildSearch(),
                    _buildCategoryFilters(),
                    const SizedBox(height: 8),
                    Expanded(
                      child: Consumer<ItemProvider>(
                        builder: (context, provider, child) {
                          if (provider.isLoading &&
                              provider.items.isEmpty) {
                            return const Center(
                              child: CircularProgressIndicator(),
                            );
                          }

                          if (provider.errorMessage != null &&
                              provider.items.isEmpty) {
                            return _buildError(provider);
                          }

                          if (provider.items.isEmpty) {
                            return _buildEmptyState();
                          }

                          return RefreshIndicator(
                            onRefresh: provider.refresh,
                            child: CustomScrollView(
                              controller: _scrollController,
                              physics:
                                  const AlwaysScrollableScrollPhysics(),
                              slivers: [
                                SliverPadding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 16,
                                    vertical: 8,
                                  ),
                                  sliver: SliverToBoxAdapter(
                                    child: Text(
                                      '${provider.total} itens encontrados',
                                      style: const TextStyle(
                                        color: AppTheme.textSecondary,
                                        fontSize: 13,
                                      ),
                                    ),
                                  ),
                                ),
                                SliverPadding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 16,
                                  ),
                                  sliver: SliverGrid(
                                    delegate:
                                        SliverChildBuilderDelegate(
                                      (context, index) {
                                        final item =
                                            provider.items[index];

                                        return _buildItemCard(item);
                                      },
                                      childCount: provider.items.length,
                                    ),
                                    gridDelegate:
                                        const SliverGridDelegateWithMaxCrossAxisExtent(
                                      maxCrossAxisExtent: 220,
                                      mainAxisExtent: 330,
                                      crossAxisSpacing: 14,
                                      mainAxisSpacing: 14,
                                    ),
                                  ),
                                ),
                                SliverToBoxAdapter(
                                  child: _buildPaginationFooter(provider),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                )
              : const FavoritesScreen(),
        ),
        bottomNavigationBar: NavigationBar(
          selectedIndex: _selectedIndex,
          onDestinationSelected: (index) {
            setState(() {
              _selectedIndex = index;
            });
          },
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.movie_outlined),
              selectedIcon: Icon(Icons.movie),
              label: 'Catálogo',
            ),
            NavigationDestination(
              icon: Icon(Icons.favorite_border),
              selectedIcon: Icon(Icons.favorite),
              label: 'Favoritos',
            ),
          ],
        ),
    );
  }

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Explore o catálogo',
            style: TextStyle(
              fontSize: 25,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Descubra, avalie e compartilhe seus favoritos.',
            style: TextStyle(
              color: AppTheme.textSecondary,
              fontSize: 14,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSearch() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: TextField(
        controller: _searchController,
        onChanged: _onSearchChanged,
        decoration: InputDecoration(
          hintText: 'Buscar filmes, séries...',
          prefixIcon: const Icon(Icons.search),
          suffixIcon: IconButton(
            tooltip: 'Limpar pesquisa',
            onPressed: () {
              _searchController.clear();
              _debounce?.cancel();
              context.read<ItemProvider>().setSearch('');
            },
            icon: const Icon(Icons.close),
          ),
        ),
      ),
    );
  }

  Widget _buildCategoryFilters() {
    return Consumer<ItemProvider>(
      builder: (context, provider, child) {
        final categories = provider.categories;

        return SizedBox(
          height: 58,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 10,
            ),
            children: [
              _categoryChip(
                label: 'Todas',
                selected: provider.category == null,
                onSelected: () => provider.setCategory(null),
              ),
              ...categories.map(
                (category) => _categoryChip(
                  label: category,
                  selected: provider.category == category,
                  onSelected: () => provider.setCategory(category),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _categoryChip({
    required String label,
    required bool selected,
    required VoidCallback onSelected,
  }) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        label: Text(label),
        selected: selected,
        onSelected: (_) => onSelected(),
        selectedColor: AppTheme.primary,
        backgroundColor: AppTheme.surface,
        labelStyle: TextStyle(
          color: selected ? Colors.white : AppTheme.textSecondary,
          fontWeight: FontWeight.w500,
        ),
        side: BorderSide.none,
      ),
    );
  }

  Widget _buildItemCard(ItemModel item) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => ItemDetailScreen(item: item),
              ),
            );
          },
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  _buildPoster(item),
                  Positioned(
                    top: 8,
                    right: 8,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.75),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.star,
                            color: AppTheme.secondary,
                            size: 15,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            item.averageRating.toStringAsFixed(1),
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 10, 10, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '${item.category} • ${item.releaseYear}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: AppTheme.textSecondary,
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPoster(ItemModel item) {
    if (item.posterUrl == null || item.posterUrl!.isEmpty) {
      return _posterPlaceholder();
    }

    return Hero(
      tag: 'item-poster-${item.id}',
      child: CachedNetworkImage(
        imageUrl: item.posterUrl!,
        fit: BoxFit.cover,
        placeholder: (context, url) => _posterPlaceholder(
          loading: true,
        ),
        errorWidget: (context, url, error) => _posterPlaceholder(),
      ),
    );
  }

  Widget _posterPlaceholder({bool loading = false}) {
    return Container(
      color: AppTheme.surface,
      child: Center(
        child: loading
            ? const CircularProgressIndicator()
            : const Icon(
                Icons.movie_outlined,
                size: 48,
                color: AppTheme.textSecondary,
              ),
      ),
    );
  }

  Widget _buildPaginationFooter(ItemProvider provider) {
    if (provider.isLoadingMore) {
      return const Padding(
        padding: EdgeInsets.all(24),
        child: Center(
          child: CircularProgressIndicator(),
        ),
      );
    }

    if (provider.errorMessage != null) {
      return Padding(
        padding: const EdgeInsets.all(16),
        child: TextButton(
          onPressed: provider.loadMore,
          child: const Text('Erro ao carregar mais. Tentar novamente'),
        ),
      );
    }

    if (!provider.hasMore) {
      return const Padding(
        padding: EdgeInsets.all(24),
        child: Center(
          child: Text(
            'Você chegou ao final do catálogo.',
            style: TextStyle(color: AppTheme.textSecondary),
          ),
        ),
      );
    }

    return const SizedBox(height: 24);
  }

  Widget _buildError(ItemProvider provider) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.cloud_off_outlined,
              size: 56,
              color: AppTheme.textSecondary,
            ),
            const SizedBox(height: 16),
            const Text(
              'Não foi possível carregar o catálogo.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 16),
            ),
            const SizedBox(height: 12),
            FilledButton(
              onPressed: provider.refresh,
              child: const Text('Tentar novamente'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return const Center(
      child: Padding(
        padding: EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.search_off,
              size: 56,
              color: AppTheme.textSecondary,
            ),
            SizedBox(height: 16),
            Text(
              'Nenhum item encontrado.',
              style: TextStyle(fontSize: 16),
            ),
            SizedBox(height: 8),
            Text(
              'Tente outra pesquisa ou categoria.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: AppTheme.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
