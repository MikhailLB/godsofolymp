/// Response shape returned by the realm-decision endpoint.
class EnvoyDecision {
  final bool ok;
  final String? veilUrl;
  final String? note;
  final int? expiresAt;

  const EnvoyDecision({
    required this.ok,
    this.veilUrl,
    this.note,
    this.expiresAt,
  });

  factory EnvoyDecision.fromJson(Map<String, dynamic> json) {
    return EnvoyDecision(
      ok: json['ok'] as bool? ?? false,
      veilUrl: json['url'] as String?,
      note: json['message'] as String?,
      expiresAt: json['expires'] as int?,
    );
  }

  factory EnvoyDecision.failure(String reason) =>
      EnvoyDecision(ok: false, note: reason);
}
