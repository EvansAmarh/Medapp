import '../../models/drug.dart';

/// Product list filters. The dashboard counts use the same rules, so a
/// number on the dashboard always matches the list it opens.
enum ProductFilter {
  all,
  active,
  expiringSoon,
  expired,
  recalled,
  flagged;

  bool matches(Drug drug, DateTime now) {
    switch (this) {
      case ProductFilter.all:
        return true;
      case ProductFilter.active:
        return !drug.recalled && !drug.isExpiredOn(now);
      case ProductFilter.expiringSoon:
        return !drug.recalled && drug.isExpiringSoonOn(now);
      case ProductFilter.expired:
        return drug.isExpiredOn(now);
      case ProductFilter.recalled:
        return drug.recalled;
      case ProductFilter.flagged:
        return drug.isSuspicious;
    }
  }

  int count(Iterable<Drug> drugs, DateTime now) =>
      drugs.where((d) => matches(d, now)).length;
}
