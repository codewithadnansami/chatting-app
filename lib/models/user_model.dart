class UserModel {
  final String id;
  final String name;
  final String email;
  final String profilePic;
  final String? username;
  final String? city;
  final String? state;
  final String? bio;
  final bool isOnline;
  final int lastSeen;
  final String? fcmToken;

  UserModel({
    required this.id,
    required this.name,
    required this.email,
    required this.profilePic,
    this.username,
    this.city,
    this.state,
    this.bio,
    this.isOnline = false,
    this.lastSeen = 0,
    this.fcmToken,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'email': email,
      'profilePic': profilePic,
      'username': username,
      'city': city,
      'state': state,
      'bio': bio,
      'isOnline': isOnline,
      'lastSeen': lastSeen,
      'fcmToken': fcmToken,
    };
  }

  factory UserModel.fromMap(Map<String, dynamic> map) {
    return UserModel(
      id: map['id'] ?? '',
      name: map['name'] ?? '',
      email: map['email'] ?? '',
      profilePic: map['profilePic'] ?? '',
      username: map['username'],
      city: map['city'],
      state: map['state'],
      bio: map['bio'],
      isOnline: map['isOnline'] ?? false,
      lastSeen: map['lastSeen'] ?? 0,
      fcmToken: map['fcmToken'],
    );
  }
}
