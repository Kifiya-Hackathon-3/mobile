import 'dart:convert';

class FaydaUserInfo {
  const FaydaUserInfo({
    required this.sub,
    required this.nameEn,
    required this.nameAm,
    required this.birthdate,
    required this.genderEn,
    required this.nationalityEn,
    required this.phoneNumber,
    required this.email,
    required this.regionEn,
    required this.zoneEn,
    required this.woredaEn,
  });

  final String sub;
  final String nameEn;
  final String nameAm;
  final String birthdate;
  final String genderEn;
  final String nationalityEn;
  final String phoneNumber;
  final String email;
  final String regionEn;
  final String zoneEn;
  final String woredaEn;

  /// First name extracted from full name for display ("Chernet Tadese Bekele" → "Chernet")
  String get firstName => nameEn.split(' ').first;

  /// Full address in English
  String get addressEn => '$woredaEn, $zoneEn, $regionEn';

  factory FaydaUserInfo.fromJson(Map<String, dynamic> json) {
    final addrEn = json['address#en'] as Map<String, dynamic>? ?? {};
    return FaydaUserInfo(
      sub: json['sub'] as String? ?? '',
      nameEn: json['name#en'] as String? ?? '',
      nameAm: json['name#am'] as String? ?? '',
      birthdate: json['birthdate'] as String? ?? '',
      genderEn: json['gender#en'] as String? ?? '',
      nationalityEn: json['nationality#en'] as String? ?? '',
      phoneNumber: json['phone_number'] as String? ?? '',
      email: json['email'] as String? ?? '',
      regionEn: addrEn['region#en'] as String? ?? '',
      zoneEn: addrEn['zone#en'] as String? ?? '',
      woredaEn: addrEn['woreda#en'] as String? ?? '',
    );
  }

  Map<String, dynamic> toJson() => {
        'sub': sub,
        'name#en': nameEn,
        'name#am': nameAm,
        'birthdate': birthdate,
        'gender#en': genderEn,
        'nationality#en': nationalityEn,
        'phone_number': phoneNumber,
        'email': email,
        'address#en': {
          'region#en': regionEn,
          'zone#en': zoneEn,
          'woreda#en': woredaEn,
        },
      };

  String toJsonString() => jsonEncode(toJson());

  factory FaydaUserInfo.fromJsonString(String s) =>
      FaydaUserInfo.fromJson(jsonDecode(s) as Map<String, dynamic>);
}
