import 'dart:convert';
import 'package:uuid/uuid.dart';

class VaultCredential {
  VaultCredential({
    required this.id,
    required this.name,
    required this.description,
    this.note,
    this.artifactType,
    this.artifactData,
    required this.createdAt,
    this.iconName,
  });

  final String id;
  final String name;
  final String description;
  final String? note;
  final String? artifactType; // 'token' | 'image' | 'file' | null
  final String? artifactData; // base64 or text content
  final DateTime createdAt;
  final String? iconName; // material icon name string

  factory VaultCredential.create({
    required String name,
    required String description,
    String? note,
    String? artifactType,
    String? artifactData,
    String? iconName,
  }) {
    return VaultCredential(
      id: const Uuid().v4(),
      name: name,
      description: description,
      note: note,
      artifactType: artifactType,
      artifactData: artifactData,
      createdAt: DateTime.now(),
      iconName: iconName,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'description': description,
    'note': note,
    'artifactType': artifactType,
    'artifactData': artifactData,
    'createdAt': createdAt.toIso8601String(),
    'iconName': iconName,
  };

  factory VaultCredential.fromJson(Map<String, dynamic> json) {
    return VaultCredential(
      id: json['id'] as String,
      name: json['name'] as String,
      description: json['description'] as String,
      note: json['note'] as String?,
      artifactType: json['artifactType'] as String?,
      artifactData: json['artifactData'] as String?,
      createdAt: DateTime.parse(json['createdAt'] as String),
      iconName: json['iconName'] as String?,
    );
  }

  String toJsonString() => jsonEncode(toJson());
}
