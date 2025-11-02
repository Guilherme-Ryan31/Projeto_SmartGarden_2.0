class UserModel {
  final String? uid; // Firebase User ID
  final String name;
  final String email;
  final String? photoUrl;
  final String? passwordHash; // Não será mais usado com Firebase Auth

  UserModel({
    this.uid,
    required this.name,
    required this.email,
    this.photoUrl,
    this.passwordHash,
  });

  // Convert to Map for Firestore
  Map<String, dynamic> toMap() {
    return {
      'uid': uid,
      'name': name,
      'email': email,
      'photoUrl': photoUrl,
    };
  }

  // Create from Firestore Map
  factory UserModel.fromMap(Map<String, dynamic> map) {
    return UserModel(
      uid: map['uid'] ?? '',
      name: map['name'] ?? '',
      email: map['email'] ?? '',
      photoUrl: map['photoUrl'],
    );
  }

  // Create a copy with updated fields
  UserModel copyWith({
    String? uid,
    String? name,
    String? email,
    String? photoUrl,
    String? passwordHash,
  }) {
    return UserModel(
      uid: uid ?? this.uid,
      name: name ?? this.name,
      email: email ?? this.email,
      photoUrl: photoUrl ?? this.photoUrl,
      passwordHash: passwordHash ?? this.passwordHash,
    );
  }
}
