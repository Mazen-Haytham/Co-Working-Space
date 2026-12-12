/// Typed route argument classes passed through [AppRouter.onGenerateRoute].
class CategoryVenuesArgs {
  final String categoryId;
  final String categoryName;

  const CategoryVenuesArgs({
    required this.categoryId,
    required this.categoryName,
  });
}
