import 'package:equatable/equatable.dart';
import '../../core/utils/nakshatra_names.dart';

class DevoteeModel extends Equatable {
  final int id;
  final String name;
  final String? phone;
  final String? email;
  final String? address;
  final int? nakshatraId;
  final String? nakshatraName;
  final String? nakshatraMalayalamName;
  final String? gothram;
  final String? notes;
  final int? bookingsCount;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const DevoteeModel({
    required this.id,
    required this.name,
    this.phone,
    this.email,
    this.address,
    this.nakshatraId,
    this.nakshatraName,
    this.nakshatraMalayalamName,
    this.gothram,
    this.notes,
    this.bookingsCount,
    this.createdAt,
    this.updatedAt,
  });

  /// The nakshatra in Malayalam script (തിരുവോണം) when the server sends
  /// it, otherwise the Malayalam name typed in English (Thiruvonam).
  String? get nakshatraDisplayName => nakshatraForDisplay(
        malayalam: nakshatraMalayalamName,
        name: nakshatraName,
      );

  factory DevoteeModel.fromJson(Map<String, dynamic> json) {
    return DevoteeModel(
      id: json['id'] as int,
      name: json['name'] as String,
      phone: json['phone'] as String?,
      email: json['email'] as String?,
      address: json['address'] as String?,
      // The backend spells it nakshathra_id / nakshathra; the older
      // nakshatra spelling is still accepted.
      nakshatraId: (json['nakshathra_id'] ?? json['nakshatra_id']) as int?,
      nakshatraName: malayalamNakshatraName(
        (json['nakshathra'] ?? json['nakshatra'])?['name'] as String? ??
            json['nakshatra_name'] as String?,
      ),
      nakshatraMalayalamName: (json['nakshathra'] ??
          json['nakshatra'])?['malayalam_name'] as String?,
      gothram: json['gothram'] as String?,
      notes: json['notes'] as String?,
      bookingsCount: json['bookings_count'] as int?,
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
      'name': name,
      'phone': phone,
      'email': email,
      'address': address,
      'nakshathra_id': nakshatraId,
      'gothram': gothram,
      'notes': notes,
    };
  }

  DevoteeModel copyWith({
    int? id,
    String? name,
    String? phone,
    String? email,
    String? address,
    int? nakshatraId,
    String? nakshatraName,
    String? nakshatraMalayalamName,
    String? gothram,
    String? notes,
    int? bookingsCount,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return DevoteeModel(
      id: id ?? this.id,
      name: name ?? this.name,
      phone: phone ?? this.phone,
      email: email ?? this.email,
      address: address ?? this.address,
      nakshatraId: nakshatraId ?? this.nakshatraId,
      nakshatraName: nakshatraName ?? this.nakshatraName,
      nakshatraMalayalamName:
          nakshatraMalayalamName ?? this.nakshatraMalayalamName,
      gothram: gothram ?? this.gothram,
      notes: notes ?? this.notes,
      bookingsCount: bookingsCount ?? this.bookingsCount,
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
        nakshatraId,
        gothram,
      ];
}

class CreateDevoteeRequest {
  final String name;
  final String? phone;
  final String? email;
  final String? address;
  final int? nakshatraId;
  final String? gothram;
  final String? notes;

  CreateDevoteeRequest({
    required this.name,
    this.phone,
    this.email,
    this.address,
    this.nakshatraId,
    this.gothram,
    this.notes,
  });

  Map<String, dynamic> toJson() {
    return {
      'name': name,
      if (phone != null) 'phone': phone,
      if (email != null) 'email': email,
      if (address != null) 'address': address,
      if (nakshatraId != null) 'nakshathra_id': nakshatraId,
      if (gothram != null) 'gothram': gothram,
      if (notes != null) 'notes': notes,
    };
  }
}
