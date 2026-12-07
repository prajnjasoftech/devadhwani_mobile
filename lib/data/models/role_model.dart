import 'package:equatable/equatable.dart';

class RoleModel extends Equatable {
  final int id;
  final String name;
  final String? guardName;

  const RoleModel({
    required this.id,
    required this.name,
    this.guardName,
  });

  factory RoleModel.fromJson(Map<String, dynamic> json) {
    return RoleModel(
      id: json['id'] as int,
      name: (json['role_name'] ?? json['name']) as String,
      guardName: json['guard_name'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'guard_name': guardName,
    };
  }

  @override
  List<Object?> get props => [id, name, guardName];
}
