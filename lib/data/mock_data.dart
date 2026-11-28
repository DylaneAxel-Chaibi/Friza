import 'package:flutter/material.dart';
import '../models/models.dart';

class MockData {
  static const categories = ['Women', 'Men', 'Kids', 'Shoes', 'Accessories'];
  static const subcategories = <String, List<String>>{
    'Women': ['Clothing', 'Coats & jackets', 'Knitwear', 'Tops & blouses'],
    'Men': ['Clothing', 'Coats & jackets', 'Knitwear', 'Tops & blouses'],
    'Kids': ['Clothing', 'Coats & jackets', 'Knitwear'],
    'Shoes': ['Sneakers', 'Boots', 'Heels'],
    'Accessories': ['Bags', 'Scarves', 'Jewelry'],
  };
  static const sizes = ['XS', 'S', 'M', 'L', 'XL'];
  static const conditions = ['New with tags', 'Very good', 'Good'];
  static const locations = ['Sidi Abdellah', 'Algiers', 'Oran'];
  static const sorts = ['Newest', 'Price: Low to High'];

  static const samplePhotos = [
    'https://images.unsplash.com/photo-1445205170230-053b83016050?w=600&q=70', // 0 dress
    'https://images.unsplash.com/photo-1591047139829-d91aecb6caea?w=600&q=70', // 1 coat
    'https://images.unsplash.com/photo-1515886657613-9f3515b0c78f?w=600&q=70', // 2 blouse
    'https://images.unsplash.com/photo-1434389677669-e08b4cac3105?w=600&q=70', // 3 knit
    'https://images.unsplash.com/photo-1551028719-00167b16eac5?w=600&q=70', // 4 jacket
    'https://images.unsplash.com/photo-1576566588028-4147f3842f27?w=600&q=70', // 5 shirt
    'https://images.unsplash.com/photo-1542291026-7eec264c27ff?w=600&q=70', // 6 sneakers
    'https://images.unsplash.com/photo-1584917865442-de89df76afd3?w=600&q=70', // 7 bag
    'https://images.unsplash.com/photo-1556905055-8f358a7a47b2?w=600&q=70', // 8 scarf
    'https://images.unsplash.com/photo-1523381210434-271e8be1f52b?w=600&q=70', // 9 kids
  ];

  static List<String> _p(List<int> idx) => [for (final i in idx) samplePhotos[i]];

  static List<Item> items() => [
        // ---- the signed-in user's own listings (Sara M.) ----
        Item(id: '13', title: 'Satin blouse', description: 'Champagne satin blouse, never worn, tags still on. Lovely drape.', category: 'Women', subcategory: 'Tops & blouses', size: 'S', condition: 'New with tags', brand: 'H&M', color: 'Champagne', location: 'Sidi Abdellah', price: 2800, photos: _p([2]), likes: 14, comments: 2, posted: '3 days ago', mine: true),
        Item(id: '14', title: 'Cream knit sweater', description: 'Soft chunky knit, warm and cosy. Worn a handful of times.', category: 'Women', subcategory: 'Knitwear', size: 'M', condition: 'Very good', brand: 'Zara', color: 'Cream', location: 'Sidi Abdellah', price: 3200, photos: _p([3]), likes: 19, comments: 4, posted: '1 week ago', mine: true),
        Item(id: '15', title: 'White canvas sneakers', description: 'Classic white canvas sneakers, clean soles.', category: 'Shoes', subcategory: 'Sneakers', size: 'M', condition: 'Good', brand: 'Converse', color: 'White', location: 'Algiers', price: 3000, photos: _p([6]), likes: 8, comments: 1, posted: '2 weeks ago', mine: true),
        Item(id: '16', title: 'Grey wool coat', description: 'Long grey wool coat. Sold!', category: 'Women', subcategory: 'Coats & jackets', size: 'L', condition: 'Very good', brand: 'Mango', color: 'Grey', location: 'Sidi Abdellah', price: 7500, photos: _p([1]), likes: 31, comments: 6, posted: '3 weeks ago', mine: true, sold: true),
        // ---- other sellers ----
        Item(id: '1', title: 'Linen summer dress', description: 'Breathable linen dress, perfect for Algiers summers. Relaxed fit with side pockets.', category: 'Women', subcategory: 'Clothing', size: 'M', condition: 'Very good', brand: 'Zara', color: 'Beige', location: 'Sidi Abdellah', price: 3500, photos: _p([0, 2]), seller: 'Amira', sellerRating: 4.9, sellerReviews: 128, likes: 24, comments: 6, posted: '2 days ago'),
        Item(id: '2', title: 'Camel wool coat', description: 'Timeless camel coat, warm and lined. Minor wear on the cuffs.', category: 'Women', subcategory: 'Coats & jackets', size: 'L', condition: 'Good', brand: 'Mango', color: 'Camel', location: 'Algiers', price: 8500, photos: _p([1]), seller: 'Yasmine', sellerRating: 4.7, sellerReviews: 54, likes: 41, comments: 9, posted: '3 days ago'),
        Item(id: '3', title: 'Oversized denim jacket', description: 'Vintage-wash denim jacket with an oversized cut.', category: 'Men', subcategory: 'Coats & jackets', size: 'L', condition: 'Good', brand: "Levi's", color: 'Blue', location: 'Algiers', price: 6000, photos: _p([4]), seller: 'Karim', sellerRating: 4.8, sellerReviews: 77, likes: 18, comments: 3, posted: '1 day ago'),
        Item(id: '4', title: 'White linen shirt', description: 'Crisp white linen shirt, never worn.', category: 'Men', subcategory: 'Tops & blouses', size: 'M', condition: 'New with tags', brand: 'Zara', color: 'White', location: 'Oran', price: 2400, photos: _p([5]), seller: 'Walid', sellerRating: 4.6, sellerReviews: 31, likes: 12, comments: 2, posted: '5 days ago'),
        Item(id: '5', title: 'Chunky knit cardigan', description: 'Oatmeal cardigan with wooden buttons.', category: 'Women', subcategory: 'Knitwear', size: 'S', condition: 'Good', brand: 'H&M', color: 'Oatmeal', location: 'Oran', price: 2900, photos: _p([3]), seller: 'Meriem', sellerRating: 4.9, sellerReviews: 92, likes: 33, comments: 5, posted: '4 days ago'),
        Item(id: '6', title: 'Kids puffer jacket', description: 'Warm navy puffer for ages 4-5. Zip and pockets in perfect shape.', category: 'Kids', subcategory: 'Coats & jackets', size: 'XS', condition: 'Very good', brand: 'Zara Kids', color: 'Navy', location: 'Oran', price: 2200, photos: _p([9]), seller: 'Lina', sellerRating: 5.0, sellerReviews: 19, likes: 9, comments: 1, posted: '6 days ago'),
        Item(id: '7', title: 'Leather tote bag', description: 'Tan leather tote with inner zip pocket. Fits a laptop.', category: 'Accessories', subcategory: 'Bags', size: 'M', condition: 'Very good', brand: 'Mango', color: 'Tan', location: 'Algiers', price: 4200, photos: _p([7]), seller: 'Nadia', sellerRating: 4.8, sellerReviews: 63, likes: 27, comments: 4, posted: '1 week ago'),
        Item(id: '8', title: 'Silk printed scarf', description: '100% silk scarf with a floral print.', category: 'Accessories', subcategory: 'Scarves', size: 'S', condition: 'New with tags', brand: 'Zara', color: 'Multicolor', location: 'Sidi Abdellah', price: 1200, photos: _p([8]), seller: 'Amira', sellerRating: 4.9, sellerReviews: 128, likes: 15, comments: 2, posted: '2 weeks ago'),
        Item(id: '9', title: 'Grey wool jumper', description: 'Fine merino-blend jumper, no bobbling.', category: 'Men', subcategory: 'Knitwear', size: 'XL', condition: 'Very good', brand: 'Massimo Dutti', color: 'Grey', location: 'Algiers', price: 3800, photos: _p([3]), seller: 'Anis', sellerRating: 4.7, sellerReviews: 40, likes: 11, comments: 1, posted: '3 days ago'),
        Item(id: '10', title: 'Retro running sneakers', description: 'Red retro runners, comfortable and lightly used.', category: 'Shoes', subcategory: 'Sneakers', size: 'M', condition: 'Good', brand: 'Nike', color: 'Red', location: 'Oran', price: 5200, photos: _p([6]), seller: 'Yacine', sellerRating: 4.5, sellerReviews: 22, likes: 36, comments: 7, posted: '2 days ago'),
        Item(id: '11', title: 'Black tailored blazer', description: 'Sharp single-breasted blazer, fully lined.', category: 'Women', subcategory: 'Coats & jackets', size: 'M', condition: 'Very good', brand: 'Zara', color: 'Black', location: 'Sidi Abdellah', price: 4500, photos: _p([1]), seller: 'Meriem', sellerRating: 4.9, sellerReviews: 92, likes: 20, comments: 3, posted: '5 days ago'),
        Item(id: '12', title: 'Kids denim dungarees', description: 'Soft denim dungarees, adjustable straps.', category: 'Kids', subcategory: 'Clothing', size: 'XS', condition: 'Good', brand: 'H&M', color: 'Blue', location: 'Sidi Abdellah', price: 1500, photos: _p([9]), seller: 'Lina', sellerRating: 5.0, sellerReviews: 19, likes: 7, comments: 0, posted: '1 week ago'),
      ];

  static List<Conversation> conversations(List<Item> items) {
    Item it(String id) => items.firstWhere((e) => e.id == id);
    final now = DateTime.now();
    return [
      Conversation(id: 'c1', other: 'Amira', item: it('13'), unread: 1, messages: [
        ChatMessage(text: 'Hi! Is the satin blouse still available?', fromMe: false, time: now.subtract(const Duration(hours: 3))),
        ChatMessage(text: 'Yes it is 😊 Happy to meet in Sidi Abdellah.', fromMe: true, time: now.subtract(const Duration(hours: 2, minutes: 40))),
        ChatMessage(text: 'Offer: ${dzd(2500)}', fromMe: false, time: now.subtract(const Duration(hours: 2)), offer: 2500),
      ]),
      Conversation(id: 'c2', other: 'Yasmine', item: it('2'), messages: [
        ChatMessage(text: 'Hi, could you do 7,500 DZD for the coat?', fromMe: true, time: now.subtract(const Duration(days: 1, hours: 2))),
        ChatMessage(text: 'Let me think about it, I can do 8,000 DZD.', fromMe: false, time: now.subtract(const Duration(days: 1))),
      ]),
      Conversation(id: 'c3', other: 'Karim', item: it('3'), messages: [
        ChatMessage(text: 'Can we meet in Algiers centre on Friday?', fromMe: false, time: now.subtract(const Duration(days: 2))),
      ]),
    ];
  }

  static List<AppNotification> notifications() => [
        AppNotification(text: 'New offer from Amira on your satin blouse', time: '2h ago', icon: Icons.local_offer_outlined),
        AppNotification(text: 'Your coat just sold!', time: '5h ago', icon: Icons.celebration_outlined),
        AppNotification(text: 'Yasmine saved your satin blouse', time: 'Yesterday', icon: Icons.favorite_border, read: true),
        AppNotification(text: 'Karim started following you', time: '2 days ago', icon: Icons.person_add_alt, read: true),
      ];

  static List<Order> orders() => [
        Order(
          item: Item(id: 'o1', title: 'Striped linen shirt', category: 'Women', subcategory: 'Tops & blouses', size: 'M', condition: 'Very good', brand: 'Zara', location: 'Algiers', price: 2600, photos: _p([5]), seller: 'Nadia'),
          date: DateTime.now().subtract(const Duration(days: 12)),
          status: 'Completed',
        ),
      ];

  static const reviews = [
    Review('Amira', 5, 'Great seller, the blouse was exactly as described!', '2 weeks ago'),
    Review('Yasmine', 5, 'Fast and friendly handover in Sidi Abdellah.', '1 month ago'),
    Review('Karim', 4, 'Good condition, a small delay replying but all fine.', '2 months ago'),
    Review('Lina', 5, 'Lovely packaging, would buy again 💛', '3 months ago'),
  ];
}
