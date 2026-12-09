
import 'item_model.dart';

class PaginationModel {
  final List<ItemModel> data;
  final PaginationMeta meta;

  PaginationModel({
    required this.data,
    required this.meta,
  });

  factory PaginationModel.fromJson(Map<String, dynamic> json) {
    return PaginationModel(
      data: (json['data'] as List<dynamic>)
          .map((item) => ItemModel.fromJson(
                Map<String, dynamic>.from(item as Map),
              ))
          .toList(),
      meta: PaginationMeta.fromJson(
        Map<String, dynamic>.from(json['meta'] as Map),
      ),
    );
  }
}

class PaginationMeta {
  final int currentPage;
  final int lastPage;
  final int total;

  PaginationMeta({
    required this.currentPage,
    required this.lastPage,
    required this.total,
  });

  factory PaginationMeta.fromJson(Map<String, dynamic> json) {
    return PaginationMeta(
      currentPage: (json['current_page'] as num).toInt(),
      lastPage: (json['last_page'] as num).toInt(),
      total: (json['total'] as num).toInt(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'current_page': currentPage,
      'last_page': lastPage,
      'total': total,
    };
  }
}
