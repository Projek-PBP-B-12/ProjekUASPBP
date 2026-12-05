// TODO

import '../models/penawaran.dart';

/// Paginated, filtered, and sorted result for Papan Berbagi (6 per page).
class BoardOffersPage {
  const BoardOffersPage({
    required this.offers,
    required this.totalCount,
    required this.allCount,
    required this.visibleCount,
    required this.pageNumber,
    required this.hasMore,
    required this.hasOrigin,
    required this.effectiveRadiusKm,
    required this.effectiveSortBy,
  });

  final List<Penawaran> offers;
  final int totalCount;
  final int allCount;
  final int visibleCount;
  final int pageNumber;
  final bool hasMore;
  final bool hasOrigin;
  final int? effectiveRadiusKm;
  final String effectiveSortBy;
}

class AppState {}

class AppStateScope {}