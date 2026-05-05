// Sentinel object used to distinguish "not provided" from "explicitly null"
const _absent = Object();

class ProductFilter {
  final String? name;
  final String? category;
  final num? minPrice;
  final num? maxPrice;
  final String? gender;
  final String? brand;
  final String? size;
  final double? minRating;
  final double? minDiscount;

  const ProductFilter({
    this.name,
    this.category,
    this.minPrice,
    this.maxPrice,
    this.gender,
    this.brand,
    this.size,
    this.minRating,
    this.minDiscount,
  });

  /// copyWith supports explicitly passing `null` to clear a field.
  /// Use named arguments; to set a field to null, pass `null` explicitly.
  ProductFilter copyWith({
    Object? name = _absent,
    Object? category = _absent,
    Object? minPrice = _absent,
    Object? maxPrice = _absent,
    Object? gender = _absent,
    Object? brand = _absent,
    Object? size = _absent,
    Object? minRating = _absent,
    Object? minDiscount = _absent,
  }) {
    return ProductFilter(
      name: identical(name, _absent) ? this.name : (name as String?),
      category:
          identical(category, _absent) ? this.category : (category as String?),
      minPrice:
          identical(minPrice, _absent) ? this.minPrice : (minPrice as num?),
      maxPrice:
          identical(maxPrice, _absent) ? this.maxPrice : (maxPrice as num?),
      gender: identical(gender, _absent) ? this.gender : (gender as String?),
      brand: identical(brand, _absent) ? this.brand : (brand as String?),
      size: identical(size, _absent) ? this.size : (size as String?),
      minRating: identical(minRating, _absent)
          ? this.minRating
          : (minRating as double?),
      minDiscount: identical(minDiscount, _absent)
          ? this.minDiscount
          : (minDiscount as double?),
    );
  }

  bool get isEmpty =>
      name == null &&
      category == null &&
      minPrice == null &&
      maxPrice == null &&
      gender == null &&
      brand == null &&
      size == null &&
      minRating == null &&
      minDiscount == null;

  static const ProductFilter empty = ProductFilter();
}
