import 'package:equatable/equatable.dart';

class TempleModel extends Equatable {
  final int id;
  final String name;
  final String? code;
  final String? address;
  final String? city;
  final String? state;
  final String? pincode;
  final String? phone;
  final String? email;
  final String? gstNumber;
  final bool isActive;
  final String? logoUrl;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const TempleModel({
    required this.id,
    required this.name,
    this.code,
    this.address,
    this.city,
    this.state,
    this.pincode,
    this.phone,
    this.email,
    this.gstNumber,
    this.isActive = true,
    this.logoUrl,
    this.createdAt,
    this.updatedAt,
  });

  factory TempleModel.fromJson(Map<String, dynamic> json) {
    return TempleModel(
      id: json['id'] as int,
      name: (json['temple_name'] ?? json['name']) as String,
      code: (json['temple_code'] ?? json['code']) as String?,
      address: json['address'] as String?,
      city: (json['district'] ?? json['city']) as String?,
      state: json['state'] as String?,
      pincode: json['pincode'] as String?,
      phone: (json['contact_number'] ?? json['phone']) as String?,
      email: json['email'] as String?,
      gstNumber: json['gst_number'] as String?,
      isActive: (json['status'] == 'active') || (json['is_active'] as bool? ?? true),
      logoUrl: (json['image_url'] ?? json['logo_url']) as String?,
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
      'code': code,
      'address': address,
      'city': city,
      'state': state,
      'pincode': pincode,
      'phone': phone,
      'email': email,
      'gst_number': gstNumber,
      'is_active': isActive,
      'logo_url': logoUrl,
      'created_at': createdAt?.toIso8601String(),
      'updated_at': updatedAt?.toIso8601String(),
    };
  }

  String get fullAddress {
    final parts = <String>[];
    if (address != null && address!.isNotEmpty) parts.add(address!);
    if (city != null && city!.isNotEmpty) parts.add(city!);
    if (state != null && state!.isNotEmpty) parts.add(state!);
    if (pincode != null && pincode!.isNotEmpty) parts.add(pincode!);
    return parts.join(', ');
  }

  @override
  List<Object?> get props => [
        id,
        name,
        code,
        address,
        city,
        state,
        pincode,
        phone,
        email,
        gstNumber,
        isActive,
        logoUrl,
        createdAt,
        updatedAt,
      ];
}
