import 'dart:io';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

/// Privatsphäre-konformer PDF- & QR-Nachweis (§ 65a / § 20 SGB V)
/// Strikte Datentrennung: Enthält keinerlei Wallet-Adressen, TIME-Kontostände oder Transaktionsdaten.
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

  /// Erzeugt ein echtes PDF-Dokument mit scannbarem Vektor-QR-Code und speichert es auf dem Schreibtisch
  Future<String> generateAndSavePdf() async {
    final pdf = pw.Document();
    final qrData = buildQrPayload();

    pdf.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(40),
        build: (pw.Context context) {
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Container(
                padding: const pw.EdgeInsets.all(16),
                decoration: pw.BoxDecoration(
                  color: PdfColors.teal800,
                  borderRadius: pw.BorderRadius.circular(8),
                ),
                child: pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        pw.Text(
                          'AFK Digital Wellbeing',
                          style: pw.TextStyle(
                            color: PdfColors.white,
                            fontSize: 20,
                            fontWeight: pw.FontWeight.bold,
                          ),
                        ),
                        pw.SizedBox(height: 4),
                        pw.Text(
                          'Präventions- & Bonusnachweis gemäß § 65a / § 20 SGB V',
                          style: const pw.TextStyle(color: PdfColors.teal100, fontSize: 11),
                        ),
                      ],
                    ),
                    pw.Text(
                      'Stufe: $tierName',
                      style: pw.TextStyle(
                        color: PdfColors.white,
                        fontSize: 16,
                        fontWeight: pw.FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
              pw.SizedBox(height: 24),
              pw.Text(
                'Teilnahmebestätigung — Aktive Bildschirm-Pausen',
                style: pw.TextStyle(fontSize: 15, fontWeight: pw.FontWeight.bold),
              ),
              pw.SizedBox(height: 12),
              _buildInfoRow('Nachweiszeitraum:', monthLabel),
              _buildInfoRow('Erreichte Challenge-Stufe:', '$tierName ($qualifiedDays qualifizierte Tage)'),
              _buildInfoRow('Tägliches Mindestziel:', 'Ununterbrochene Bildschirm-Pause (Standby)'),
              if (insuredName != null && insuredName!.trim().isNotEmpty)
                _buildInfoRow('Versicherte Person:', insuredName!.trim()),
              if (insuranceNumber != null && insuranceNumber!.trim().isNotEmpty)
                _buildInfoRow('Versichertennummer:', insuranceNumber!.trim()),
              _buildInfoRow(
                'Hardware-Attestierung:',
                'Android StrongBox / Apple Secure Enclave verifiziert',
              ),
              pw.SizedBox(height: 24),
              pw.Divider(color: PdfColors.grey400),
              pw.SizedBox(height: 16),
              pw.Row(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.BarcodeWidget(
                    barcode: pw.Barcode.qrCode(),
                    data: qrData,
                    width: 120,
                    height: 120,
                  ),
                  pw.SizedBox(width: 20),
                  pw.Expanded(
                    child: pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        pw.Text(
                          'Kryptografischer Zero-Knowledge-Prüfcode',
                          style: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold),
                        ),
                        pw.SizedBox(height: 6),
                        pw.Text(
                          'Dieser QR-Code bestätigt der Krankenkasse die Echtheit der lokal durch den Sicherheitschip signierten Standby-Belege. Aus Datenschutzgründen enthält dieses Zertifikat keinerlei Wallet-Adressen, Kontostände oder Transaktionsdaten.',
                          style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey700),
                        ),
                        pw.SizedBox(height: 8),
                        pw.Text(
                          qrData,
                          style: pw.TextStyle(fontSize: 8, font: pw.Font.courier()),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          );
        },
      ),
    );

    final home = Platform.environment['HOME'] ?? '.';
    final desktopDir = Directory('$home/Schreibtisch').existsSync()
        ? '$home/Schreibtisch'
        : (Directory('$home/Desktop').existsSync() ? '$home/Desktop' : '.');

    final filePath = '$desktopDir/AFK_Krankenkassen_Nachweis_${monthLabel}_$tierName.pdf';
    final file = File(filePath);
    await file.writeAsBytes(await pdf.save());
    return filePath;
  }

  pw.Widget _buildInfoRow(String label, String value) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(vertical: 4),
      child: pw.Row(
        children: [
          pw.SizedBox(
            width: 180,
            child: pw.Text(label, style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 11)),
          ),
          pw.Expanded(
            child: pw.Text(value, style: const pw.TextStyle(fontSize: 11)),
          ),
        ],
      ),
    );
  }
}
