import '../../core/enums/user_role.dart';

class UserModel {
  final int id;
  final String name;
  final String email;
  final UserRole role;
  final String? phone;
  final String? mpesaNumber;
  final String? idNumber;
  final String? profilePhoto;
  final bool isActive;

  const UserModel({
    required this.id,
    required this.name,
    required this.email,
    required this.role,
    this.phone,
    this.mpesaNumber,
    this.idNumber,
    this.profilePhoto,
    required this.isActive,
  });

  factory UserModel.fromJson(Map<String, dynamic> json) {
    return UserModel(
      id:           json['id'] as int,
      name:         json['name'] as String,
      email:        json['email'] as String,
      role:         UserRole.fromString(json['role'] as String),
      phone:        json['phone'] as String?,
      mpesaNumber:  json['mpesa_number'] as String?,
      idNumber:     json['id_number'] as String?,
      profilePhoto: json['profile_photo'] as String?,
      isActive:     json['is_active'] as bool? ?? true,
    );
  }

  Map<String, dynamic> toJson() => {
    'id':           id,
    'name':         name,
    'email':        email,
    'role':         role.name,
    'phone':        phone,
    'mpesa_number': mpesaNumber,
    'id_number':    idNumber,
    'is_active':    isActive,
  };
}