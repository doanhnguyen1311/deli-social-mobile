
import 'package:deli_social_mobile/model/User/Provider.dart';
import 'package:deli_social_mobile/model/User/Province.dart';
import 'package:deli_social_mobile/model/User/Setting.dart';
import 'package:deli_social_mobile/model/User/profile.dart';

class User {
  final String createAt;
  final String email;
  final String id;
  final String? lastLoginAt;
  final String? lastSeen;
  final bool? online;
  final String? phoneNumber;
  final Profile profile;
  final Provider? provider;
  final Province province;
  final Setting settings;
  final String status;
  final String username;

  User({
    required this.createAt,
    required this.email,
    required this.id,
    this.lastLoginAt,
    this.lastSeen,
    this.online,
    this.phoneNumber,
    required this.profile,
    this.provider,
    required this.province,
    required this.settings,
    required this.status,
    required this.username,
  });

  // 🔹 Parse JSON → User
  factory User.fromJson(Map<String, dynamic> json) {
    return User(
      createAt: json['createdAt'] ?? '',
      email: json['email'] ?? '',
      id: json['id'] ?? '',
      lastLoginAt: json['lastLoginAt'],
      lastSeen: json['lastSeen'],
      online: json['online'],
      phoneNumber: json['phoneNumber'],
      profile: Profile.fromJson(json['profile']),
      provider: json['provider'] != null
          ? Provider.fromJson(json['provider'])
          : null,
      province: Province.fromJson(json['province']),
      settings: Setting.fromJson(json['settings']),
      status: json['status'] ?? '',
      username: json['username'] ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'email': email,
      'username': username,
      'status': status,
      'createdAt': createAt,
      'lastLoginAt': lastLoginAt,
      'lastSeen': lastSeen,
      'online': online,
      'phoneNumber': phoneNumber,
      'profile': profile.toJson(),
      'provider': provider?.toJson(),
      'province': province.toJson(),
      'settings': settings.toJson(),
    };
  }
}
