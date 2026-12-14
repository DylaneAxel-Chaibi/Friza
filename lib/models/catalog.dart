/// Stable catalog keys used by filters, the sell form, and category badges.
///
/// Values are persisted on listings exactly as written here. Screens translate
/// them through `context.trCat`, `context.trSub`, `context.trCond`, and
/// `context.trSort`, so changing a label never changes stored data.
class Catalog {
  const Catalog._();

  static const categories = ['Women', 'Men', 'Kids', 'Shoes', 'Accessories'];

  static const subcategories = <String, List<String>>{
    'Women': ['Clothing', 'Coats & jackets', 'Knitwear', 'Tops & blouses'],
    'Men': ['Clothing', 'Coats & jackets', 'Knitwear', 'Tops & blouses'],
    'Kids': ['Clothing', 'Coats & jackets', 'Knitwear'],
    'Shoes': ['Sneakers', 'Boots', 'Heels'],
    'Accessories': ['Bags', 'Scarves', 'Jewelry'],
  };

  static const sizes = ['XS', 'S', 'M', 'L', 'XL'];
  static const conditions = [
    'New with tags',
    'New without tags',
    'Very good',
    'Good',
    'Satisfactory',
    'Needs repair / Worn',
  ];
  static const sorts = ['Newest', 'Price: Low to High'];

  static List<String> subcategoriesOf(String category) =>
      subcategories[category] ?? const <String>[];
}
