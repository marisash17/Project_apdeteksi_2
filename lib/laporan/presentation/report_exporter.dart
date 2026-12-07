import 'dart:io';
import 'dart:typed_data';

import 'package:media_store_plus/media_store_plus.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:share_plus/share_plus.dart';

import 'package:apdeteksi/laporan/domain/report.dart';
import 'package:apdeteksi/laporan/presentation/simple_xlsx.dart';

const _bulan = [
  'Januari',
  'Februari',
  'Maret',
  'April',
  'Mei',
  'Juni',
  'Juli',
  'Agustus',
  'September',
  'Oktober',
  'November',
  'Desember',
];

String _two(int v) => v.toString().padLeft(2, '0');
String _tgl(DateTime d) => '${d.day} ${_bulan[d.month - 1]} ${d.year}';
String _iso(DateTime d) => '${d.year}-${_two(d.month)}-${_two(d.day)}';
String _jam(DateTime d) => '${_two(d.hour)}:${_two(d.minute)}';

String _periode(Report r) => _iso(r.start) == _iso(r.end)
    ? _tgl(r.start)
    : '${_tgl(r.start)} - ${_tgl(r.end)}';

const _catatan =
    'Lengkap = Apron, Sepatu, Sarung tangan, dan Kacamata atau Helm las '
    'terdeteksi.';

const _mimeXlsx =
    'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet';

/// Membuat file laporan (Excel / PDF) dari data yang sedang tampil.
///
/// - [export]: menyimpan file ke folder pilihan pengguna (misalnya Download)
///   lewat dialog "Simpan sebagai".
/// - [share]: membuka menu bagikan HP (WhatsApp, email, dsb).
///
/// Catatan: `ExportType.csv` menghasilkan file Excel (.xlsx) yang sudah
/// berformat, karena CSV tidak bisa menyimpan warna, border, dan lebar kolom.
class ReportExporter {
  const ReportExporter();

  /// Membuat isi file sesuai jenisnya.
  Future<({Uint8List bytes, String ext, String mime})> _build(
    ExportType type,
    Report report,
  ) async {
    switch (type) {
      case ExportType.csv:
        return (
          bytes: Uint8List.fromList(_buildXlsx(report)),
          ext: 'xlsx',
          mime: _mimeXlsx,
        );
      case ExportType.pdf:
        return (
          bytes: Uint8List.fromList(await _buildPdf(report)),
          ext: 'pdf',
          mime: 'application/pdf',
        );
    }
  }

  String _nama(Report r) => 'laporan_apd_${_iso(r.start)}_sd_${_iso(r.end)}';

  /// Simpan ke folder pilihan pengguna (misalnya Download).
  /// Mengembalikan false kalau pengguna membatalkan.
   /// Simpan langsung ke folder Download/APDeteksi tanpa dialog.
  /// Mengembalikan false kalau gagal.
  Future<bool> export(ExportType type, Report report) async {
    final f = await _build(type, report);

    // Android 12 ke bawah butuh izin; Android 13+ tidak (hasilnya diabaikan).
    await Permission.storage.request();

    // Tulis dulu ke folder sementara, nama file harus sudah final.
    final dir = await getTemporaryDirectory();
    final file = File('${dir.path}/${_nama(report)}.${f.ext}');
    await file.writeAsBytes(f.bytes);

    final hasil = await MediaStore().saveFile(
      tempFilePath: file.path,
      dirType: DirType.download,
      dirName: DirName.download,
    );

    if (await file.exists()) await file.delete();
    return hasil != null;
  }

  /// Buka menu bagikan HP (WhatsApp, email, dsb).
  Future<void> share(ExportType type, Report report) async {
    final f = await _build(type, report);
    final dir = await getTemporaryDirectory();
    final file = File('${dir.path}/${_nama(report)}.${f.ext}');
    await file.writeAsBytes(f.bytes);

    await SharePlus.instance.share(
      ShareParams(
        files: [XFile(file.path, mimeType: f.mime)],
        subject: 'Laporan Deteksi APD (${_periode(report)})',
      ),
    );
  }

  // ---------------------------------------------------------------- Excel

  /// Satu tabel rapi: judul, periode, header berwarna, satu baris per hari
  /// (urut dari tanggal terlama), lalu baris total. Angka tetap diambil dari
  /// data laporan, tidak dihitung ulang.
  List<int> _buildXlsx(Report r) {
    final rows = [...r.rows]..sort((a, b) => a.date.compareTo(b.date));

    final s = XlsxSheet(columnWidths: const [22, 16, 12, 16, 12]);

    s.merged('Laporan Rekapitulasi Deteksi APD', XlsxStyle.title, height: 28);
    s.merged('Periode: ${_periode(r)}', XlsxStyle.periode, height: 20);
    s.row(
      const ['Tanggal', 'Pemeriksaan', 'Lengkap', 'Tidak Lengkap', 'Skor (%)'],
      XlsxStyle.header,
      height: 22,
    );

    if (rows.isEmpty) {
      s.merged('Tidak ada data', XlsxStyle.rowA);
    }
    for (var i = 0; i < rows.length; i++) {
      final row = rows[i];
      s.row(
        [
          _tgl(row.date),
          row.checked,
          row.complete,
          row.checked - row.complete,
          row.score,
        ],
        i.isEven ? XlsxStyle.rowA : XlsxStyle.rowB,
      );
    }

    s.row(
      [
        'Total',
        r.summary.total,
        r.summary.complete,
        r.summary.lacking,
        r.summary.rate,
      ],
      XlsxStyle.total,
    );

    s.skip();
    s.merged(_catatan, XlsxStyle.note);

    return s.toBytes();
  }

  // ------------------------------------------------------------------ PDF

  pw.Widget _cell(String text, {bool bold = false, bool right = false}) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      child: pw.Text(
        text,
        textAlign: right ? pw.TextAlign.right : pw.TextAlign.left,
        style: pw.TextStyle(
          fontSize: 10.5,
          fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal,
        ),
      ),
    );
  }

  Future<List<int>> _buildPdf(Report r) async {
    final now = DateTime.now();
    final doc = pw.Document(title: 'Laporan Deteksi APD');

    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(36),
        build: (context) => [
          pw.Text(
            'Laporan Rekapitulasi Deteksi APD',
            style: pw.TextStyle(fontSize: 18, fontWeight: pw.FontWeight.bold),
          ),
          pw.SizedBox(height: 6),
          pw.Text('Periode: ${_periode(r)}',
              style: const pw.TextStyle(fontSize: 11)),
          pw.Text('Dibuat: ${_tgl(now)} ${_jam(now)}',
              style: const pw.TextStyle(fontSize: 11)),
          pw.SizedBox(height: 16),
          pw.Table(
            border: pw.TableBorder.all(color: PdfColors.grey400),
            columnWidths: const {
              0: pw.FlexColumnWidth(1),
              1: pw.FlexColumnWidth(1),
              2: pw.FlexColumnWidth(1),
              3: pw.FlexColumnWidth(1),
            },
            children: [
              pw.TableRow(
                decoration: const pw.BoxDecoration(color: PdfColors.grey300),
                children: [
                  _cell('Total pemeriksaan', bold: true),
                  _cell('Lengkap', bold: true),
                  _cell('Kurang', bold: true),
                  _cell('Kepatuhan', bold: true),
                ],
              ),
              pw.TableRow(
                children: [
                  _cell('${r.summary.total}'),
                  _cell('${r.summary.complete}'),
                  _cell('${r.summary.lacking}'),
                  _cell('${r.summary.rate}%'),
                ],
              ),
            ],
          ),
          pw.SizedBox(height: 18),
          pw.Text(
            'Rekap harian',
            style: pw.TextStyle(fontSize: 13, fontWeight: pw.FontWeight.bold),
          ),
          pw.SizedBox(height: 6),
          pw.Table(
            border: pw.TableBorder.all(color: PdfColors.grey400),
            columnWidths: const {
              0: pw.FlexColumnWidth(2.2),
              1: pw.FlexColumnWidth(1.4),
              2: pw.FlexColumnWidth(1.2),
              3: pw.FlexColumnWidth(1.6),
              4: pw.FlexColumnWidth(1),
            },
            children: [
              pw.TableRow(
                decoration: const pw.BoxDecoration(color: PdfColors.grey300),
                children: [
                  _cell('Tanggal', bold: true),
                  _cell('Pemeriksaan', bold: true, right: true),
                  _cell('Lengkap', bold: true, right: true),
                  _cell('Tidak Lengkap', bold: true, right: true),
                  _cell('Skor', bold: true, right: true),
                ],
              ),
              if (r.rows.isEmpty)
                pw.TableRow(
                  children: [
                    _cell('Tidak ada data'),
                    _cell('', right: true),
                    _cell('', right: true),
                    _cell('', right: true),
                    _cell('', right: true),
                  ],
                ),
              for (final row in r.rows)
                pw.TableRow(
                  children: [
                    _cell(_tgl(row.date)),
                    _cell('${row.checked}', right: true),
                    _cell('${row.complete}', right: true),
                    _cell('${row.checked - row.complete}', right: true),
                    _cell('${row.score}%', right: true),
                  ],
                ),
            ],
          ),
          pw.SizedBox(height: 14),
          pw.Text(
            _catatan,
            style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey700),
          ),
        ],
      ),
    );

    return doc.save();
  }
}