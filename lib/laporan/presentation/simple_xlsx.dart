import 'dart:convert';
import 'dart:typed_data';

/// Penulis file .xlsx sederhana tanpa paket tambahan.
///
/// Dipakai karena paket `excel` meminta `archive` 3.x, sedangkan proyek ini
/// sudah memakai `archive` 4.x lewat `dependency_overrides: image: 4.8.0`,
/// sehingga keduanya bentrok. File .xlsx hanyalah zip berisi XML, jadi cukup
/// ditulis langsung.

/// Nomor gaya sel yang tersedia (lihat `_stylesXml`).
class XlsxStyle {
  XlsxStyle._();

  static const title = 1; // judul: latar navy, teks putih tebal
  static const periode = 2; // baris keterangan: latar abu muda
  static const header = 3; // header kolom: kuning, tebal, border
  static const rowA = 4; // baris data putih, border
  static const rowB = 5; // baris data abu muda, border
  static const total = 6; // baris total: kuning, tebal, border
  static const note = 7; // catatan: miring, kecil
}

class XlsxSheet {
  XlsxSheet({required this.columnWidths});

  /// Lebar tiap kolom (dalam karakter). Panjang list = jumlah kolom.
  final List<double> columnWidths;

  final List<String> _rows = [];
  final List<String> _merges = [];
  int _next = 1;

  int get _lastCol => columnWidths.length - 1;

  /// Satu baris biasa. Panjang [values] harus sama dengan jumlah kolom.
  /// Nilai angka ditulis sebagai angka, selain itu sebagai teks.
  void row(List<Object?> values, int style, {double? height}) {
    final r = _next++;
    final cells = [
      for (var c = 0; c < values.length; c++) _cell(c, r, values[c], style),
    ];
    _rows.add('<row r="$r"${_ht(height)}>${cells.join()}</row>');
  }

  /// Satu baris yang digabung selebar tabel (untuk judul dan catatan).
  void merged(String text, int style, {double? height}) {
    final r = _next++;
    final cells = [
      _cell(0, r, text, style),
      for (var c = 1; c <= _lastCol; c++) _cell(c, r, null, style),
    ];
    _rows.add('<row r="$r"${_ht(height)}>${cells.join()}</row>');
    _merges.add('A$r:${_col(_lastCol)}$r');
  }

  /// Lewati satu baris (baris kosong).
  void skip() => _next++;

  Uint8List toBytes() {
    final cols = [
      for (var i = 0; i < columnWidths.length; i++)
        '<col min="${i + 1}" max="${i + 1}" '
            'width="${columnWidths[i]}" customWidth="1"/>',
    ].join();
    final merges = _merges.isEmpty
        ? ''
        : '<mergeCells count="${_merges.length}">'
              '${_merges.map((m) => '<mergeCell ref="$m"/>').join()}'
              '</mergeCells>';

    final sheet =
        '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
        '<worksheet xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main">'
        '<cols>$cols</cols>'
        '<sheetData>${_rows.join()}</sheetData>'
        '$merges'
        '</worksheet>';

    return _zipStore([
      ('[Content_Types].xml', _contentTypes),
      ('_rels/.rels', _rootRels),
      ('xl/workbook.xml', _workbook),
      ('xl/_rels/workbook.xml.rels', _workbookRels),
      ('xl/styles.xml', _stylesXml),
      ('xl/worksheets/sheet1.xml', sheet),
    ]);
  }

  // ---------------------------------------------------------------- sel

  static String _ht(double? h) =>
      h == null ? '' : ' ht="$h" customHeight="1"';

  static String _col(int c) => String.fromCharCode(65 + c);

  static String _esc(String s) => s
      .replaceAll('&', '&amp;')
      .replaceAll('<', '&lt;')
      .replaceAll('>', '&gt;')
      .replaceAll('"', '&quot;');

  static String _cell(int col, int row, Object? v, int style) {
    final ref = '${_col(col)}$row';
    if (v == null) return '<c r="$ref" s="$style"/>';
    if (v is num) return '<c r="$ref" s="$style"><v>$v</v></c>';
    return '<c r="$ref" s="$style" t="inlineStr">'
        '<is><t xml:space="preserve">${_esc('$v')}</t></is></c>';
  }
}

// ------------------------------------------------------------------- ZIP

/// Zip tanpa kompresi ("stored"). Cukup untuk .xlsx dan tidak butuh paket.
Uint8List _zipStore(List<(String, String)> files) {
  final out = BytesBuilder();
  final central = BytesBuilder();

  void u16(BytesBuilder b, int v) =>
      b.add([v & 0xFF, (v >> 8) & 0xFF]);
  void u32(BytesBuilder b, int v) => b.add([
    v & 0xFF,
    (v >> 8) & 0xFF,
    (v >> 16) & 0xFF,
    (v >> 24) & 0xFF,
  ]);

  const dosTime = 0x0000;
  const dosDate = 0x0021; // 1 Jan 1980

  for (final f in files) {
    final name = utf8.encode(f.$1);
    final data = utf8.encode(f.$2);
    final crc = _crc32(data);
    final offset = out.length;

    // local file header
    u32(out, 0x04034b50);
    u16(out, 20); // versi minimum
    u16(out, 0x0800); // nama file UTF-8
    u16(out, 0); // tanpa kompresi
    u16(out, dosTime);
    u16(out, dosDate);
    u32(out, crc);
    u32(out, data.length);
    u32(out, data.length);
    u16(out, name.length);
    u16(out, 0);
    out.add(name);
    out.add(data);

    // central directory header
    u32(central, 0x02014b50);
    u16(central, 20); // dibuat oleh
    u16(central, 20); // versi minimum
    u16(central, 0x0800);
    u16(central, 0);
    u16(central, dosTime);
    u16(central, dosDate);
    u32(central, crc);
    u32(central, data.length);
    u32(central, data.length);
    u16(central, name.length);
    u16(central, 0); // extra
    u16(central, 0); // komentar
    u16(central, 0); // nomor disk
    u16(central, 0); // atribut internal
    u32(central, 0); // atribut eksternal
    u32(central, offset);
    central.add(name);
  }

  final cdOffset = out.length;
  final cdBytes = central.toBytes();
  out.add(cdBytes);

  // end of central directory
  u32(out, 0x06054b50);
  u16(out, 0);
  u16(out, 0);
  u16(out, files.length);
  u16(out, files.length);
  u32(out, cdBytes.length);
  u32(out, cdOffset);
  u16(out, 0);

  return out.toBytes();
}

final List<int> _crcTable = () {
  final t = List<int>.filled(256, 0);
  for (var n = 0; n < 256; n++) {
    var c = n;
    for (var k = 0; k < 8; k++) {
      c = (c & 1) != 0 ? (0xEDB88320 ^ (c >> 1)) : (c >> 1);
    }
    t[n] = c;
  }
  return t;
}();

int _crc32(List<int> data) {
  var crc = 0xFFFFFFFF;
  for (final b in data) {
    crc = _crcTable[(crc ^ b) & 0xFF] ^ (crc >> 8);
  }
  return (crc ^ 0xFFFFFFFF) & 0xFFFFFFFF;
}

// ------------------------------------------------------- bagian XML tetap

const _contentTypes =
    '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
    '<Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types">'
    '<Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/>'
    '<Default Extension="xml" ContentType="application/xml"/>'
    '<Override PartName="/xl/workbook.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.sheet.main+xml"/>'
    '<Override PartName="/xl/worksheets/sheet1.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.worksheet+xml"/>'
    '<Override PartName="/xl/styles.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.styles+xml"/>'
    '</Types>';

const _rootRels =
    '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
    '<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">'
    '<Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/officeDocument" Target="xl/workbook.xml"/>'
    '</Relationships>';

const _workbook =
    '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
    '<workbook xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main" '
    'xmlns:r="http://schemas.openxmlformats.org/officeDocument/2006/relationships">'
    '<sheets><sheet name="Laporan" sheetId="1" r:id="rId1"/></sheets>'
    '</workbook>';

const _workbookRels =
    '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
    '<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">'
    '<Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/worksheet" Target="worksheets/sheet1.xml"/>'
    '<Relationship Id="rId2" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/styles" Target="styles.xml"/>'
    '</Relationships>';

// Urutan <xf> di cellXfs = nomor gaya pada XlsxStyle.
const _stylesXml = '''<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<styleSheet xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main">
<fonts count="5">
<font><sz val="11"/><name val="Calibri"/></font>
<font><b/><sz val="11"/><name val="Calibri"/></font>
<font><b/><sz val="14"/><color rgb="FFFFFFFF"/><name val="Calibri"/></font>
<font><sz val="10"/><name val="Calibri"/></font>
<font><i/><sz val="9"/><color rgb="FF555555"/><name val="Calibri"/></font>
</fonts>
<fills count="6">
<fill><patternFill patternType="none"/></fill>
<fill><patternFill patternType="gray125"/></fill>
<fill><patternFill patternType="solid"><fgColor rgb="FF1F2A44"/><bgColor indexed="64"/></patternFill></fill>
<fill><patternFill patternType="solid"><fgColor rgb="FFFFC93C"/><bgColor indexed="64"/></patternFill></fill>
<fill><patternFill patternType="solid"><fgColor rgb="FFF1F3F6"/><bgColor indexed="64"/></patternFill></fill>
<fill><patternFill patternType="solid"><fgColor rgb="FFFFFFFF"/><bgColor indexed="64"/></patternFill></fill>
</fills>
<borders count="2">
<border><left/><right/><top/><bottom/><diagonal/></border>
<border><left style="thin"><color rgb="FFBFBFBF"/></left><right style="thin"><color rgb="FFBFBFBF"/></right><top style="thin"><color rgb="FFBFBFBF"/></top><bottom style="thin"><color rgb="FFBFBFBF"/></bottom><diagonal/></border>
</borders>
<cellStyleXfs count="1"><xf numFmtId="0" fontId="0" fillId="0" borderId="0"/></cellStyleXfs>
<cellXfs count="8">
<xf numFmtId="0" fontId="0" fillId="0" borderId="0" xfId="0"/>
<xf numFmtId="0" fontId="2" fillId="2" borderId="0" xfId="0" applyFont="1" applyFill="1" applyAlignment="1"><alignment horizontal="center" vertical="center"/></xf>
<xf numFmtId="0" fontId="3" fillId="4" borderId="0" xfId="0" applyFont="1" applyFill="1" applyAlignment="1"><alignment horizontal="left" vertical="center" indent="1"/></xf>
<xf numFmtId="0" fontId="1" fillId="3" borderId="1" xfId="0" applyFont="1" applyFill="1" applyBorder="1" applyAlignment="1"><alignment horizontal="center" vertical="center"/></xf>
<xf numFmtId="0" fontId="0" fillId="5" borderId="1" xfId="0" applyFill="1" applyBorder="1" applyAlignment="1"><alignment horizontal="center" vertical="center"/></xf>
<xf numFmtId="0" fontId="0" fillId="4" borderId="1" xfId="0" applyFill="1" applyBorder="1" applyAlignment="1"><alignment horizontal="center" vertical="center"/></xf>
<xf numFmtId="0" fontId="1" fillId="3" borderId="1" xfId="0" applyFont="1" applyFill="1" applyBorder="1" applyAlignment="1"><alignment horizontal="center" vertical="center"/></xf>
<xf numFmtId="0" fontId="4" fillId="0" borderId="0" xfId="0" applyFont="1" applyAlignment="1"><alignment horizontal="left" vertical="center"/></xf>
</cellXfs>
<cellStyles count="1"><cellStyle name="Normal" xfId="0" builtinId="0"/></cellStyles>
</styleSheet>''';