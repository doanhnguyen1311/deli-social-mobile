import 'package:deli_social_mobile/model/enum/Gender.dart';

class Profile {
  final String? address;
  final String? avatarUrl;
  final String? bio;
  final String? birthday;
  final String? coverPhotoUrl;
  final Gender? gender;
  final String? location;
  final String? website;
  final String? fullName;

  Profile({
    this.address,
    this.avatarUrl,
    this.bio,
    this.birthday,
    this.coverPhotoUrl,
    this.gender,
    this.location,
    this.website,
    this.fullName,
  });

  factory Profile.fromJson(Map<String, dynamic> json) {
    return Profile(
      address: json['address'],
      avatarUrl: json['avatarUrl'],
      bio: json['bio'],
      birthday: json['birthday'],
      coverPhotoUrl: json['coverPhotoUrl'],
      gender: Gender.fromValue(json['gender']),
      location: json['location'],
      website: json['website'],
      fullName: json['fullName'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'address': address,
      'avatarUrl': avatarUrl,
      'bio': bio,
      'birthday': birthday,
      'coverPhotoUrl': coverPhotoUrl,
      'gender': gender?.value,
      'location': location,
      'website': website,
      'fullName': fullName,
    };
  }
}
