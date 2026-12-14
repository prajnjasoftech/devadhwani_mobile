import 'package:dio/dio.dart';
import 'package:equatable/equatable.dart';

/// Deity types the backend accepts (`deity_type`: main, sub, upadevata).
enum DeityType {
  main('main', 'Main Deity'),
  sub('sub', 'Sub Deity'),
  upadevata('upadevata', 'Upadevata');

  final String value;
  final String label;

  const DeityType(this.value, this.label);

  static DeityType fromValue(String? value) => DeityType.values.firstWhere(
        (t) => t.value == value,
        orElse: () => DeityType.sub,
      );
}

/// Full deity record from GET /deities (DeityResource), used by the
/// Deities settings screens. The booking form uses the lighter lookup
/// `DeityModel` from /deities/all instead.
class DeityDetailModel extends Equatable {
  final int id;
  final String name;
  final String? sanskritName;
  final String? description;
  final String? imageUrl;
  final DeityType deityType;
  final String deityTypeLabel;
  final int displayOrder;
  final bool isActive;

  const DeityDetailModel({
    required this.id,
    required this.name,
    this.sanskritName,
    this.description,
    this.imageUrl,
    required this.deityType,
    required this.deityTypeLabel,
    this.displayOrder = 0,
    this.isActive = true,
  });

  factory DeityDetailModel.fromJson(Map<String, dynamic> json) {
    final type = DeityType.fromValue(json['deity_type'] as String?);
    return DeityDetailModel(
      id: json['id'] as int,
      name: json['name'] as String? ?? '',
      sanskritName: json['sanskrit_name'] as String?,
      description: json['description'] as String?,
      imageUrl: json['image_url'] as String?,
      deityType: type,
      deityTypeLabel: json['deity_type_label'] as String? ?? type.label,
      displayOrder: (json['display_order'] as num?)?.toInt() ?? 0,
      isActive: json['is_active'] == true || json['is_active'] == 1,
    );
  }

  @override
  List<Object?> get props => [
        id,
        name,
        sanskritName,
        description,
        imageUrl,
        deityType,
        deityTypeLabel,
        displayOrder,
        isActive,
      ];
}

/// Body for POST /deities and PUT /deities/{id}. Sent as multipart form
/// data, like the web form, so an image can go with it.
class DeityRequest {
  final String name;
  final String? sanskritName;
  final String? description;
  final DeityType deityType;
  final int displayOrder;
  final bool isActive;

  /// Local path of a newly picked image; null keeps the current image.
  final String? imagePath;

  const DeityRequest({
    required this.name,
    this.sanskritName,
    this.description,
    required this.deityType,
    this.displayOrder = 0,
    this.isActive = true,
    this.imagePath,
  });

  Future<FormData> toFormData({bool isUpdate = false}) async {
    final formData = FormData.fromMap({
      'name': name,
      'sanskrit_name': sanskritName ?? '',
      'description': description ?? '',
      'deity_type': deityType.value,
      'display_order': displayOrder,
      'is_active': isActive ? '1' : '0',
      // Laravel only reads multipart bodies on POST, so updates are sent
      // as POST with a _method override, as the web form does.
      if (isUpdate) '_method': 'PUT',
    });

    if (imagePath != null) {
      formData.files.add(
        MapEntry(
          'image',
          await MultipartFile.fromFile(
            imagePath!,
            filename: imagePath!.split(RegExp(r'[\\/]')).last,
          ),
        ),
      );
    }

    return formData;
  }
}
