import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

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
  String? sellerId;
  String? sellerWilaya;
  double sellerRating;
  int sellerReviews;
  int likes;
  int comments;
  String posted;
  bool mine;
  bool sold;
  String status;
  String? buyerId;
  String commune;
  String? sellerAvatar;
  String? sellerPhone;
  double? latitude;
  double? longitude;

  /// Raw bytes captured from the image picker. Kept only in memory so the
  /// uploader can call `uploadBinary` with real `XFile.readAsBytes()` data;
  /// never persisted or sent to the UI as an image source.
  final List<Uint8List> photoBytes;

  /// Picked image files (from the image picker). Kept only in memory so the
  /// backend uploader can read each file's bytes with `readAsBytes()`;
  /// never persisted or used as an image source.
  final List<XFile> photoFiles;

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
    this.seller = '',
    this.sellerId,
    this.sellerWilaya,
    this.sellerRating = 0,
    this.sellerReviews = 0,
    this.likes = 0,
    this.comments = 0,
    this.posted = 'just_now',
    this.mine = false,
    this.sold = false,
    this.status = 'active',
    this.buyerId,
    this.commune = '',
    this.sellerAvatar,
    this.sellerPhone,
    this.latitude,
    this.longitude,
    this.photoBytes = const <Uint8List>[],
    this.photoFiles = const <XFile>[],
  });

  String get locationLabel => commune.isEmpty ? location : '$location ($commune)';
  IconData get icon => categoryIcon(category);
  bool get isSold => sold || status.toLowerCase() == 'sold';
}

class ChatMessage {
  final String text;
  final bool fromMe;
  final DateTime time;
  final int? offer;
  final String? messageType;
  final String? offerStatus;
  final String? messageId;
  final String? senderId;
  ChatMessage({required this.text, required this.fromMe, required this.time, this.offer, this.messageType, this.offerStatus, this.messageId, this.senderId});
}

class Conversation {
  final String id;
  final String other;
  final String? otherId;
  final Item item;
  final List<ChatMessage> messages;
  int unread;
  Conversation({
    required this.id,
    required this.other,
    this.otherId,
    required this.item,
    required this.messages,
    this.unread = 0,
  });
  ChatMessage get last => messages.last;
  String get otherName => other.isNotEmpty ? other : (item.mine ? '' : item.seller);
  String? get otherAvatar => item.mine ? null : item.sellerAvatar;
}

class AppNotification {
  final String? id;
  final String type;
  final String? referenceId;
  final String text;
  final String title;
  final String body;
  final String time;
  final IconData icon;
  bool read;
  AppNotification({
    this.id,
    this.type = 'general',
    this.referenceId,
    required this.text,
    this.title = '',
    this.body = '',
    required this.time,
    required this.icon,
    this.read = false,
  });
}

class Review {
  final String id;
  final String orderId;
  final String listingId;
  final String listingTitle;
  final String sellerId;
  final DateTime? createdAt;
  final String author;
  final int stars;
  final String text;
  final String when;
  const Review(
    this.author,
    this.stars,
    this.text,
    this.when, {
    this.id = '',
    this.orderId = '',
    this.listingId = '',
    this.listingTitle = '',
    this.sellerId = '',
    this.createdAt,
  });
}

class Order {
  final String id;
  final Item item;
  final DateTime date;
  String status;
  String? buyerId;
  String? sellerId;
  String buyerName;
  Order({
    String? id,
    required this.item,
    required this.date,
    this.status = 'Awaiting cash handover',
    this.buyerId,
    this.sellerId,
    this.buyerName = '',
  }) : id = id ?? 'o${date.microsecondsSinceEpoch}';
}

class Comment {
  final String author;
  final String text;
  final DateTime? createdAt;
  String id;
  final String userId;
  Comment(this.author, this.text, {this.createdAt, this.id = '', this.userId = ''});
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

class PublicProfile {
  final String id;
  final String name;
  final String username;
  final String wilaya;
  final String bio;
  final String? avatarUrl;
  final DateTime? createdAt;

  const PublicProfile({
    required this.id,
    required this.name,
    this.username = '',
    this.wilaya = '',
    this.bio = '',
    this.avatarUrl,
    this.createdAt,
  });

  factory PublicProfile.fromRow(Map<String, dynamic> r) => PublicProfile(
        id: '${r['id'] ?? ''}',
        name: (r['name'] as String?)?.trim() ?? '',
        username: (r['username'] as String?)?.trim() ?? '',
        wilaya: (r['wilaya'] as String?)?.trim() ?? '',
        bio: (r['bio'] as String?)?.trim() ?? '',
        avatarUrl: (r['avatar_url'] as String?)?.trim(),
        createdAt: DateTime.tryParse('${r['created_at'] ?? ''}'),
      );
}
