import 'package:flutter/material.dart';

IconData categoryIcon(String c) {
  switch (c) {
    case 'Shoes':
      return Icons.directions_walk;
    case 'Accessories':
      return Icons.shopping_bag_outlined;
    case 'Kids':
      return Icons.child_care;
    default:
      return Icons.checkroom;
  }
}

/// 3500 -> "3,500 DZD"
String dzd(int v) {
  final s = v.toString();
  final b = StringBuffer();
  for (var i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) b.write(',');
    b.write(s[i]);
  }
  return '$b DZD';
}

class Item {
  final String id;
  String title;
  String description;
  String category;
  String subcategory;
  String brand;
  String size;
  String condition;
  String location;
  String color;
  int price;
  List<String> photos;
  String seller;
  double sellerRating;
  int sellerReviews;
  int likes;
  int comments;
  String posted;
  bool mine;
  bool sold; 
  String commune;
  String? sellerAvatar;

  Item({
    required this.id,
    required this.title,
    this.description = '',
    required this.category,
    this.subcategory = 'Clothing',
    this.brand = '',
    required this.size,
    required this.condition,
    required this.location,
    this.color = '',
    required this.price,
    required this.photos,
    this.seller = 'Sara M.',
    this.sellerRating = 4.8,
    this.sellerReviews = 36,
    this.likes = 0,
    this.comments = 0,
    this.posted = 'Just now',
    this.mine = false,
    this.sold = false,
    this.commune = '',
    this.sellerAvatar,
  });

  String get locationLabel => commune.isEmpty ? location : '$location ($commune)';
  IconData get icon => categoryIcon(category);
}

class ChatMessage {
  final String text;
  final bool fromMe;
  final DateTime time;
  final int? offer;
  ChatMessage({required this.text, required this.fromMe, required this.time, this.offer});
}

class Conversation {
  final String id;
  final String other;
  final Item item;
  final List<ChatMessage> messages;
  int unread;
  Conversation({required this.id, required this.other, required this.item, required this.messages, this.unread = 0});
  ChatMessage get last => messages.last;
  String get otherName => item.mine ? other : item.seller;
  String? get otherAvatar => item.mine ? null : item.sellerAvatar;
}

class AppNotification {
  final String text;
  final String time;
  final IconData icon;
  bool read;
  AppNotification({required this.text, required this.time, required this.icon, this.read = false});
}

class Review {
  final String author;
  final int stars;
  final String text;
  final String when;
  const Review(this.author, this.stars, this.text, this.when);
}

class Order {
  final Item item;
  final DateTime date;
  String status;
  Order({required this.item, required this.date, this.status = 'Awaiting cash handover'});
}

class Comment {
  final String author;
  final String text;
  const Comment(this.author, this.text);
}

class UserProfile {
  final String id;
  final String name;
  final String username; // stored with leading "@"
  final String bio;
  final String wilaya;   // e.g. "16 - Alger (Sidi Abdellah)"
  final String phone;    // optional, only for hand-off coordination
  final String? avatarPath; // local file path from image_picker

  const UserProfile({
    required this.id,
    required this.name,
    required this.username,
    required this.bio,
    required this.wilaya,
    this.phone = '',
    this.avatarPath,
  });

  UserProfile copyWith({
    String? name,
    String? username,
    String? bio,
    String? wilaya,
    String? phone,
    String? avatarPath,
    bool removeAvatar = false,
  }) =>
      UserProfile(
        id: id,
        name: name ?? this.name,
        username: username ?? this.username,
        bio: bio ?? this.bio,
        wilaya: wilaya ?? this.wilaya,
        phone: phone ?? this.phone,
        avatarPath: removeAvatar ? null : (avatarPath ?? this.avatarPath),
      );
}
