import 'package:cloud_firestore/cloud_firestore.dart';

enum UserRole { student, parent, psychiatrist, admin }

class UserModel {
  final String uid;
  final String email;
  final String fullName;
  final String? phoneNumber;
  final UserRole role;
  final String? profileImageUrl;
  final DateTime createdAt;
  final DateTime? lastLoginAt;
  final bool isActive;
  final bool isApproved; // Optional; e.g. legacy admin flows
  final String? linkedParentId; // For students linked to parents
  final List<String>? linkedChildrenIds; // For parents with linked children
  final Map<String, dynamic>? additionalInfo;

  UserModel({
    required this.uid,
    required this.email,
    required this.fullName,
    this.phoneNumber,
    required this.role,
    this.profileImageUrl,
    required this.createdAt,
    this.lastLoginAt,
    this.isActive = true,
    this.isApproved = false,
    this.linkedParentId,
    this.linkedChildrenIds,
    this.additionalInfo,
  });

  factory UserModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return UserModel(
      uid: doc.id,
      email: data['email'] ?? '',
      fullName: data['fullName'] ?? '',
      phoneNumber: data['phoneNumber'],
      role: UserRole.values.firstWhere(
        (e) => e.name == data['role'],
        orElse: () => UserRole.parent,
      ),
      profileImageUrl: data['profileImageUrl'],
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      lastLoginAt: (data['lastLoginAt'] as Timestamp?)?.toDate(),
      isActive: data['isActive'] ?? true,
      isApproved: data['isApproved'] ?? false,
      linkedParentId: data['linkedParentId'],
      linkedChildrenIds: data['linkedChildrenIds'] != null
          ? List<String>.from(data['linkedChildrenIds'])
          : null,
      additionalInfo: data['additionalInfo'],
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'email': email,
      'fullName': fullName,
      'phoneNumber': phoneNumber,
      'role': role.name,
      'profileImageUrl': profileImageUrl,
      'createdAt': Timestamp.fromDate(createdAt),
      'lastLoginAt': lastLoginAt != null ? Timestamp.fromDate(lastLoginAt!) : null,
      'isActive': isActive,
      'isApproved': isApproved,
      'linkedParentId': linkedParentId,
      'linkedChildrenIds': linkedChildrenIds,
      'additionalInfo': additionalInfo,
    };
  }

  UserModel copyWith({
    String? uid,
    String? email,
    String? fullName,
    String? phoneNumber,
    UserRole? role,
    String? profileImageUrl,
    DateTime? createdAt,
    DateTime? lastLoginAt,
    bool? isActive,
    bool? isApproved,
    String? linkedParentId,
    List<String>? linkedChildrenIds,
    Map<String, dynamic>? additionalInfo,
  }) {
    return UserModel(
      uid: uid ?? this.uid,
      email: email ?? this.email,
      fullName: fullName ?? this.fullName,
      phoneNumber: phoneNumber ?? this.phoneNumber,
      role: role ?? this.role,
      profileImageUrl: profileImageUrl ?? this.profileImageUrl,
      createdAt: createdAt ?? this.createdAt,
      lastLoginAt: lastLoginAt ?? this.lastLoginAt,
      isActive: isActive ?? this.isActive,
      isApproved: isApproved ?? this.isApproved,
      linkedParentId: linkedParentId ?? this.linkedParentId,
      linkedChildrenIds: linkedChildrenIds ?? this.linkedChildrenIds,
      additionalInfo: additionalInfo ?? this.additionalInfo,
    );
  }

  /// Parent-facing app: legacy [UserRole.student] accounts use the same experience.
  bool get isParentAppUser =>
      role == UserRole.parent || role == UserRole.student;

  String get roleDisplayName {
    switch (role) {
      case UserRole.student:
        return 'Parent';
      case UserRole.parent:
        return 'Parent';
      case UserRole.psychiatrist:
        return 'Psychiatrist';
      case UserRole.admin:
        return 'Admin';
    }
  }

  String get initials {
    final names = fullName.split(' ');
    if (names.length >= 2) {
      return '${names[0][0]}${names[1][0]}'.toUpperCase();
    }
    return fullName.isNotEmpty ? fullName[0].toUpperCase() : 'U';
  }
}


