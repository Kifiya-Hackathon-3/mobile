class Issuer {
  const Issuer({
    required this.id,
    required this.name,
    required this.organization,
    required this.country,
    required this.active,
    required this.suspended,
  });
  final String id;
  final String name;
  final String? organization;
  final String? country;
  final bool active;    // true when trusted=true and suspended=false
  final bool suspended;

  factory Issuer.fromJson(Map<String, dynamic> json) {
    final trusted = json['trusted'] as bool? ?? false;
    final suspended = json['suspended'] as bool? ?? false;
    return Issuer(
      id: json['id'] as String,
      name: json['name'] as String,
      organization: json['organization'] as String?,
      country: json['country'] as String?,
      active: trusted && !suspended,
      suspended: suspended,
    );
  }
}
