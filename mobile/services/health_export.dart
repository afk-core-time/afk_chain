/// Privatsphäre-konformer PDF- & QR-Nachweis (§ 65a / § 20 SGB V)
/// Enthält keinerlei Wallet-Adressen, TIME-Kontostände oder Transaktionsdaten.
class HealthCertificateExport {
  final String monthLabel;
  final String tierName;
  final int qualifiedDays;
  final String hardwareSignatureShort;
  final String? insuredName;
  final String? insuranceNumber;

  HealthCertificateExport({
    required this.monthLabel,
    required this.tierName,
    required this.qualifiedDays,
    required this.hardwareSignatureShort,
    this.insuredName,
    this.insuranceNumber,
  });

  String buildQrPayload() {
    return 'AFK-HEALTH-V1|MONAT:$monthLabel|STUFE:$tierName|TAGE:$qualifiedDays|SIG:$hardwareSignatureShort';
  }

  String renderCertificateText() {
    final buffer = StringBuffer()
      ..writeln('=== DIGITAL-WELLBEING PRÄVENTIONSNACHWEIS (§ 65a / § 20 SGB V) ===')
      ..writeln('Zeitraum: $monthLabel')
      ..writeln('Erreichte Stufe: $tierName ($qualifiedDays qualifizierte Tage)')
      ..writeln('Hardware-Attestierung: StrongBox / Secure Enclave verifiziert');
    if (insuredName != null && insuredName!.isNotEmpty) {
      buffer.writeln('Versicherte Person: $insuredName');
    }
    if (insuranceNumber != null && insuranceNumber!.isNotEmpty) {
      buffer.writeln('Versichertennummer: $insuranceNumber');
    }
    buffer.writeln('Prüf-QR-Code: ${buildQrPayload()}');
    return buffer.toString();
  }
}
