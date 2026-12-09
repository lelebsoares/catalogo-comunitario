
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:dio/dio.dart';
import '../core/theme/app_theme.dart';
import '../models/item_model.dart';
import '../models/review_model.dart';
import '../repositories/item_repository.dart';

class ItemDetailScreen extends StatefulWidget {
  final ItemModel item;

  const ItemDetailScreen({
    super.key,
    required this.item,
  });

  @override
  State<ItemDetailScreen> createState() => _ItemDetailScreenState();
}

class _ItemDetailScreenState extends State<ItemDetailScreen> {
  late Future<ItemModel> _itemFuture;

  bool _isFavorite = false;
  bool _favoriteLoading = false;
  bool _reviewLoading = false;

  @override
  void initState() {
    super.initState();
    _isFavorite = widget.item.isFavorite;
    _loadItem();
  }

  String _getFriendlyError(dynamic error) {
    if (error is DioException) {
      if (error.type == DioExceptionType.connectionError ||
          error.type == DioExceptionType.connectionTimeout ||
          error.type == DioExceptionType.receiveTimeout) {
        return 'Sem conexão com a internet. Verifique sua conexão e tente novamente.';
      }

      if (error.response?.statusCode == 401) {
        return 'Sua sessão expirou. Entre novamente no aplicativo.';
      }

      if (error.response?.statusCode == 404) {
        return 'Esta obra não foi encontrada.';
      }
    }

    return 'Não foi possível concluir a operação. Tente novamente.';
  }
  void _loadItem() {
    _itemFuture = context
        .read<ItemRepository>()
        .getItemById(widget.item.id);
  }

  Future<void> _refresh() async {
    setState(_loadItem);

    try {
      await _itemFuture;
    } catch (_) {
      // O FutureBuilder exibirá o estado de erro.
    }
  }

  Future<void> _toggleFavorite() async {
    if (_favoriteLoading) return;

    setState(() => _favoriteLoading = true);

    try {
      final repository = context.read<ItemRepository>();

      if (_isFavorite) {
        await repository.removeFavorite(widget.item.id);
      } else {
        await repository.addFavorite(widget.item.id);
      }

      if (!mounted) return;

      setState(() {
        _isFavorite = !_isFavorite;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _isFavorite
                ? 'Obra adicionada aos favoritos!'
                : 'Obra removida dos favoritos.',
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(_getFriendlyError(e)),
        ),
      );
      } finally {
          if (mounted) {
            setState(() => _favoriteLoading = false);
          }
        }
      }

  Future<void> _showReviewDialog() async {
    int rating = 5;
    final commentController = TextEditingController();

    final result = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: const Text('Avaliar obra'),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Sua nota:'),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: Slider(
                          value: rating.toDouble(),
                          min: 1,
                          max: 5,
                          divisions: 4,
                          label: '$rating estrelas',
                          onChanged: (value) {
                            setDialogState(() {
                              rating = value.round();
                            });
                          },
                        ),
                      ),
                      Text(
                        '$rating ★',
                        style: const TextStyle(
                          color: AppTheme.secondary,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: commentController,
                    maxLines: 3,
                    maxLength: 500,
                    decoration: const InputDecoration(
                      labelText: 'Comentário',
                      hintText: 'Conte o que achou da obra...',
                      alignLabelWithHint: true,
                    ),
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext),
                  child: const Text('Cancelar'),
                ),
                FilledButton(
                  onPressed: () {
                    Navigator.pop(
                      dialogContext,
                      {
                        'rating': rating,
                        'comment': commentController.text.trim(),
                      },
                    );
                  },
                  child: const Text('Enviar avaliação'),
                ),
              ],
            );
          },
        );
      },
    );

    commentController.dispose();

    if (result == null || !mounted) return;

    await _submitReview(
      rating: result['rating'] as int,
      comment: result['comment'] as String,
    );
  }

  Future<void> _submitReview({
    required int rating,
    required String comment,
  }) async {
    setState(() => _reviewLoading = true);

    try {
      await context.read<ItemRepository>().submitReview(
            itemId: widget.item.id,
            rating: rating,
            comment: comment,
          );

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Avaliação enviada com sucesso!'),
        ),
      );

      await _refresh();
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(_getFriendlyError(e)),
        ),
      );
      } finally {
      if (mounted) {
        setState(() => _reviewLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Detalhes da obra'),
        actions: [
          IconButton(
            tooltip: 'Favoritar',
            onPressed: _favoriteLoading ? null : _toggleFavorite,
            icon: _favoriteLoading
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Icon(
                    _isFavorite ? Icons.favorite : Icons.favorite_border,
                    color: _isFavorite ? Colors.redAccent : null,
                  ),
          ),
        ],
      ),
      body: FutureBuilder<ItemModel>(
        future: _itemFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(),
            );
          }

          if (snapshot.hasError || !snapshot.hasData) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.cloud_off_outlined,
                      size: 50,
                      color: AppTheme.textSecondary,
                    ),
                    const SizedBox(height: 16),
                    Text(
                      snapshot.hasError
                          ? _getFriendlyError(snapshot.error)
                          : 'Não foi possível encontrar os detalhes desta obra.',
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 12),
                    FilledButton(
                      onPressed: _refresh,
                      child: const Text('Tentar novamente'),
                    ),
                  ],
                ),
              ),
            );
          }

          final item = snapshot.data!;

          return RefreshIndicator(
            onRefresh: _refresh,
            child: ListView(
              padding: const EdgeInsets.only(bottom: 32),
              children: [
                _buildPoster(item),
                Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.title,
                        style: const TextStyle(
                          fontSize: 26,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          _infoChip(item.category),
                          _infoChip('${item.releaseYear}'),
                          _infoChip(
                            '★ ${item.averageRating.toStringAsFixed(1)}',
                            color: AppTheme.secondary,
                          ),
                        ],
                      ),
                      const SizedBox(height: 28),
                      const Text(
                        'Sinopse',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        item.synopsis?.isNotEmpty == true
                            ? item.synopsis!
                            : 'Nenhuma sinopse disponível para esta obra.',
                        style: const TextStyle(
                          color: AppTheme.textSecondary,
                          fontSize: 15,
                          height: 1.6,
                        ),
                      ),
                      const SizedBox(height: 30),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Avaliações',
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          Text(
                            '${item.reviews.length} avaliações',
                            style: const TextStyle(
                              color: AppTheme.textSecondary,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      FilledButton.icon(
                        onPressed: _reviewLoading
                            ? null
                            : _showReviewDialog,
                        icon: _reviewLoading
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : const Icon(Icons.rate_review_outlined),
                        label: const Text('Escrever avaliação'),
                      ),
                      const SizedBox(height: 20),
                      if (item.reviews.isEmpty)
                        const Text(
                          'Esta obra ainda não possui avaliações.',
                          style: TextStyle(
                            color: AppTheme.textSecondary,
                          ),
                        )
                      else
                        ...item.reviews.map(_buildReviewCard),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildPoster(ItemModel item) {
    return SizedBox(
      height: 360,
      width: double.infinity,
      child: item.posterUrl == null || item.posterUrl!.isEmpty
          ? Container(
              color: AppTheme.surface,
              child: const Icon(
                Icons.movie_outlined,
                size: 80,
                color: AppTheme.textSecondary,
              ),
            )
          : Hero(
              tag: 'item-poster-${item.id}',
              child: CachedNetworkImage(
                imageUrl: item.posterUrl!,
                fit: BoxFit.contain,
                placeholder: (context, url) => const Center(
                  child: CircularProgressIndicator(),
                ),
                errorWidget: (context, url, error) => Container(
                  color: AppTheme.surface,
                  child: const Icon(
                    Icons.broken_image_outlined,
                    size: 60,
                  ),
                ),
              ),
            ),
    );
  }

  Widget _infoChip(
    String label, {
    Color? color,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 12,
        vertical: 7,
      ),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color ?? AppTheme.textSecondary,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  Widget _buildReviewCard(ReviewModel review) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const CircleAvatar(
                  radius: 18,
                  child: Icon(Icons.person_outline, size: 20),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    review.userName,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                Text(
                  '${review.rating} ★',
                  style: const TextStyle(
                    color: AppTheme.secondary,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            if (review.comment != null &&
                review.comment!.isNotEmpty) ...[
              const SizedBox(height: 12),
              Text(
                review.comment!,
                style: const TextStyle(
                  color: AppTheme.textSecondary,
                  height: 1.4,
                ),
              ),
            ],
            if (review.createdAt != null) ...[
              const SizedBox(height: 8),
              Text(
                '${review.createdAt!.day.toString().padLeft(2, '0')}/'
                '${review.createdAt!.month.toString().padLeft(2, '0')}/'
                '${review.createdAt!.year}',
                style: const TextStyle(
                  color: AppTheme.textSecondary,
                  fontSize: 12,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
