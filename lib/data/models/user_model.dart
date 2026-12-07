import 'package:equatable/equatable.dart';

import 'role_model.dart';
import 'temple_model.dart';

class UserModel extends Equatable {
  final int id;
  final String name;
  final String phone;
  final String? email;
  final bool mustResetPassword;
  final bool isActive;
  final List<RoleModel> roles;
  final TempleModel? temple;
  final List<String> permissions;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const UserModel({
    required this.id,
    required this.name,
    required this.phone,
    this.email,
    this.mustResetPassword = false,
    this.isActive = true,
    this.roles = const [],
    this.temple,
    this.permissions = const [],
    this.createdAt,
    this.updatedAt,
  });

  factory UserModel.fromJson(Map<String, dynamic> json) {
    // Handle roles: API returns 'role' (singular object) not 'roles' (array)
    List<RoleModel> roles = [];
    if (json['roles'] != null) {
      roles = (json['roles'] as List<dynamic>)
          .map((e) => RoleModel.fromJson(e as Map<String, dynamic>))
          .toList();
    } else if (json['role'] != null) {
      roles = [RoleModel.fromJson(json['role'] as Map<String, dynamic>)];
    }

    return UserModel(
      id: json['id'] as int,
      name: json['name'] as String,
      phone: (json['contact_number'] ?? json['phone']) as String,
      email: json['email'] as String?,
      mustResetPassword: json['must_reset_password'] as bool? ?? false,
      isActive: json['is_active'] as bool? ?? true,
      roles: roles,
      temple: json['temple'] != null
          ? TempleModel.fromJson(json['temple'] as Map<String, dynamic>)
          : null,
      permissions: (json['permissions'] as List<dynamic>?)
              ?.map((e) => e as String)
              .toList() ??
          [],
      createdAt: json['created_at'] != null
          ? DateTime.parse(json['created_at'] as String)
          : null,
      updatedAt: json['updated_at'] != null
          ? DateTime.parse(json['updated_at'] as String)
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'phone': phone,
      'email': email,
      'must_reset_password': mustResetPassword,
      'is_active': isActive,
      'roles': roles.map((e) => e.toJson()).toList(),
      'temple': temple?.toJson(),
      'permissions': permissions,
      'created_at': createdAt?.toIso8601String(),
      'updated_at': updatedAt?.toIso8601String(),
    };
  }

  bool hasPermission(String permission) {
    return permissions.contains(permission);
  }

  bool hasAnyPermission(List<String> perms) {
    return perms.any((p) => permissions.contains(p));
  }

  bool hasAllPermissions(List<String> perms) {
    return perms.every((p) => permissions.contains(p));
  }

  String get primaryRoleName {
    return roles.isNotEmpty ? roles.first.name : 'User';
  }

  UserModel copyWith({
    int? id,
    String? name,
    String? phone,
    String? email,
    bool? mustResetPassword,
    bool? isActive,
    List<RoleModel>? roles,
    TempleModel? temple,
    List<String>? permissions,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return UserModel(
      id: id ?? this.id,
      name: name ?? this.name,
      phone: phone ?? this.phone,
      email: email ?? this.email,
      mustResetPassword: mustResetPassword ?? this.mustResetPassword,
      isActive: isActive ?? this.isActive,
      roles: roles ?? this.roles,
      temple: temple ?? this.temple,
      permissions: permissions ?? this.permissions,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  List<Object?> get props => [
        id,
        name,
        phone,
        email,
        mustResetPassword,
        isActive,
        roles,
        temple,
        permissions,
        createdAt,
        updatedAt,
      ];
}
