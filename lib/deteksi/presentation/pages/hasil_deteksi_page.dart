import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_colors.dart';
import '../../../shell/nav_provider.dart';
import '../../domain/entities/apd_item.dart';
import '../../domain/entities/apd_snapshot.dart';
import '../../domain/usecases/forward_chaining.dart';
import '../widgets/apd_snapshot_view.dart';

const _kGreenDark = Color(0xFF2E8B3D);
const _kGreenIcon = Color(0xFF3FAE5A);
const _kGreenPill = Color(0xFFBFE8C7);
const _kRed = Color(0xFFE5484D);
const _kRedDark = Color(0xFFB3202A);
const _kRedPill = Color(0xFFF8B4B4);
const _kOrange = Color(0xFFF5A524);
const _kCardBorder = Color(0xFFD9D4C2);

const _hari = ['Senin', 'Selasa', 'Rabu', 'Kamis', 'Jumat', 'Sabtu', 'Minggu'];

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

String _tanggal(DateTime d) =>
    '${_hari[d.weekday - 1]}, ${d.day} ${_bulan[d.month - 1]} ${d.year}';

String _jam(DateTime d) {
  String two(int v) => v.toString().padLeft(2, '0');
  return '${two(d.hour)}:${two(d.minute)}:${two(d.second)}';
}

const _pengganti = {'kacamata', 'helm_las'};

/// Kacamata dan helm las saling menggantikan. Untuk inferensi, jika salah
/// satunya terdeteksi maka keduanya dianggap terpenuhi.
Set<String> _idsDenganPengganti(List<ApdItem> items) {
  final ids = {for (final i in items) if (i.isDetected) i.id};
  if (ids.any(_pengganti.contains)) ids.addAll(_pengganti);
  return ids;
}

/// Nama APD pengganti jika [item] kacamata/helm las yang tidak terdeteksi
/// tapi pasangannya terdeteksi. Selain itu null.
String? _penggantiUntuk(List<ApdItem> items, ApdItem item) {
  if (item.isDetected || !_pengganti.contains(item.id)) return null;
  for (final o in items) {
    if (o.id != item.id && _pengganti.contains(o.id) && o.isDetected) {
      return o.name;
    }
  }
  return null;
}

String _gabung(List<String> names) {
  if (names.length <= 1) return names.join();
  return '${names.sublist(0, names.length - 1).join(', ')} dan ${names.last}';
}

/// Halaman detail hasil deteksi.
///
/// Menutup dengan `pop(true)` saat tombol "Periksa lagi" ditekan, supaya
/// halaman sebelumnya bisa mengosongkan hasil.
class HasilDeteksiPage extends ConsumerWidget {
  const HasilDeteksiPage({
    super.key,
    required this.items,
    required this.waktu,
    this.snapshot,
    this.onKeRiwayat,
  });

  final List<ApdItem> items;
  final DateTime waktu;

  /// Foto hasil tangkapan kamera beserta rasio gambarnya (opsional).
  /// Bounding box digambar di atasnya. Jika null, kartu tampil hitam.
  final ApdSnapshot? snapshot;

  final VoidCallback? onKeRiwayat;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final detected = items.where((e) => e.isDetected).length;
    final adaPengganti = items.any((e) => _pengganti.contains(e.id));
    final penggantiOk = items.any(
      (e) => _pengganti.contains(e.id) && e.isDetected,
    );
    final missing = <String>[
      for (final e in items)
        if (!_pengganti.contains(e.id) && !e.isDetected) e.name,
      if (adaPengganti && !penggantiOk) 'Kacamata atau Helm las',
    ];
    final totalWajib =
        items.where((e) => !_pengganti.contains(e.id)).length +
        (adaPengganti ? 1 : 0);
    final complete = items.isNotEmpty && missing.isEmpty;

    final String title;
    final String message;
    if (complete) {
      title = 'APD lengkap';
      message = 'Semua $totalWajib APD wajib terdeteksi';
    } else if (detected == 0) {
      title = 'APD tidak lengkap';
      message = 'Belum ada APD yang terdeteksi';
    } else {
      title = 'APD tidak lengkap';
      message = '${_gabung(missing)} tidak terdeteksi';
    }

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: AppColors.cream,
        body: SafeArea(
          child: Column(
            children: [
              _Header(waktu: waktu),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
                  child: Column(
                    children: [
                      _FadeIn(
                        child: _PreviewCard(
                          waktu: waktu,
                          snapshot: snapshot,
                          items: items,
                        ),
                      ),
                      const SizedBox(height: 16),
                      _FadeIn(
                        delay: const Duration(milliseconds: 90),
                        child: _ResultAlert(
                          complete: complete,
                          title: title,
                          message: message,
                        ),
                      ),
                      const SizedBox(height: 16),
                      _FadeIn(
                        delay: const Duration(milliseconds: 180),
                        child: _ResultList(items: items),
                      ),
                      const SizedBox(height: 16),
                      _KartuInferensi(
                        hasil: forwardChain(_idsDenganPengganti(items)),
                      ),
                    ],
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                decoration: BoxDecoration(
                  color: AppColors.cream,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.06),
                      blurRadius: 14,
                      offset: const Offset(0, -4),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: SizedBox(
                        height: 52,
                        child: OutlinedButton(
                          onPressed: () {
                            ref
                                .read(navIndexProvider.notifier)
                                .select(2); // tab Riwayat
                            Navigator.of(context).pop();
                            onKeRiwayat?.call();
                          },
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppColors.navy,
                            backgroundColor: Colors.white.withValues(
                              alpha: 0.6,
                            ),
                            side: BorderSide(
                              color: AppColors.navy.withValues(alpha: 0.4),
                              width: 1.4,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                          ),
                          child: const Text(
                            'Ke Riwayat',
                            style: TextStyle(
                              fontSize: 14.5,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: SizedBox(
                        height: 52,
                        child: ElevatedButton.icon(
                          onPressed: () => Navigator.of(context).pop(true),
                          icon: const Icon(
                            Icons.center_focus_strong_rounded,
                            size: 19,
                          ),
                          label: const Text(
                            'Periksa lagi',
                            style: TextStyle(
                              fontSize: 14.5,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.navy,
                            foregroundColor: Colors.white,
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _KartuInferensi extends StatelessWidget {
  const _KartuInferensi({required this.hasil});
  final HasilInferensi hasil;

  @override
  Widget build(BuildContext context) {
    final warna = switch (hasil.status) {
      StatusApd.lengkap => _kGreenDark,
      StatusApd.peringatan => _kOrange,
      StatusApd.bahaya => _kRedDark,
    };
    final ikon = switch (hasil.status) {
      StatusApd.lengkap => Icons.verified_rounded,
      StatusApd.peringatan => Icons.warning_amber_rounded,
      StatusApd.bahaya => Icons.error_rounded,
    };
    final adaSaran = hasil.kurang.isNotEmpty;

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: warna.withValues(alpha: 0.35)),
        boxShadow: [
          BoxShadow(
            color: warna.withValues(alpha: 0.10),
            blurRadius: 14,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Garis warna di tepi kiri menandai tingkat status.
            Container(width: 6, color: warna),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 36,
                          height: 36,
                          decoration: BoxDecoration(
                            color: warna.withValues(alpha: 0.14),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(ikon, color: warna, size: 21),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            'Status: ${hasil.status.label}',
                            style: TextStyle(
                              color: warna,
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ],
                    ),
                    if (adaSaran) ...[
                      const SizedBox(height: 12),
                      Divider(
                        height: 1,
                        thickness: 1,
                        color: AppColors.navy.withValues(alpha: 0.08),
                      ),
                      const SizedBox(height: 10),
                      for (final k in hasil.kurang)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 4),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Padding(
                                padding: const EdgeInsets.only(top: 6),
                                child: Container(
                                  width: 6,
                                  height: 6,
                                  decoration: BoxDecoration(
                                    color: warna,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  '${kRekomendasi[k]}',
                                  style: const TextStyle(
                                    color: AppColors.navy,
                                    fontSize: 13,
                                    height: 1.35,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.waktu});
  final DateTime waktu;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 6),
      child: Row(
        children: [
          // Tombol kembali: sama dengan halaman Pengaturan
          InkWell(
            onTap: () => Navigator.of(context).pop(),
            borderRadius: BorderRadius.circular(14),
            child: Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.border),
              ),
              child: const Icon(
                Icons.arrow_back_ios_new_rounded,
                size: 20,
                color: AppColors.navy,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Hasil Deteksi',
                  style: TextStyle(
                    color: AppColors.navy,
                    fontSize: 21,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.3,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  _tanggal(waktu),
                  style: TextStyle(
                    color: AppColors.navy.withValues(alpha: 0.6),
                    fontSize: 12.5,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _PreviewCard extends StatelessWidget {
  const _PreviewCard({
    required this.waktu,
    required this.items,
    this.snapshot,
  });

  final DateTime waktu;
  final List<ApdItem> items;
  final ApdSnapshot? snapshot;

  @override
  Widget build(BuildContext context) {
    final snap = snapshot;
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.18),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: AspectRatio(
        // foto dari kamera berbentuk potret, jadi kartu dibuat lebih tinggi
        aspectRatio: snap != null ? 0.8 : 1.28,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(22),
          child: Stack(
            fit: StackFit.expand,
            children: [
              if (snap != null)
                ApdSnapshotView(snapshot: snap, items: items)
              else
                const ColoredBox(color: Colors.black),
              // gradien tipis agar teks selalu terbaca di atas foto
              const IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Color(0x99000000),
                        Color(0x00000000),
                        Color(0xB3000000),
                      ],
                      stops: [0, 0.22, 1],
                    ),
                  ),
                ),
              ),
              Positioned(
                top: 12,
                left: 12,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.4),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.2),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.schedule_rounded,
                        size: 13,
                        color: Colors.white,
                      ),
                      const SizedBox(width: 5),
                      Text(
                        _jam(waktu),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 0.3,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const Positioned(
                left: 12,
                bottom: 12,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _LegendDot(color: _kGreenIcon, text: 'APD terdeteksi'),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LegendDot extends StatelessWidget {
  const _LegendDot({required this.color, required this.text});
  final Color color;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.4),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withValues(alpha: 0.2)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(shape: BoxShape.circle, color: color),
          ),
          const SizedBox(width: 7),
          Text(
            text,
            style: const TextStyle(color: Colors.white, fontSize: 11.5),
          ),
        ],
      ),
    );
  }
}

class _ResultAlert extends StatelessWidget {
  const _ResultAlert({
    required this.complete,
    required this.title,
    required this.message,
  });

  final bool complete;
  final String title;
  final String message;

  @override
  Widget build(BuildContext context) {
    final accent = complete ? _kGreenDark : _kRedDark;
    final iconColor = complete ? _kGreenIcon : _kRed;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: complete ? const Color(0xFFDDF3E1) : const Color(0xFFFAC9C9),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: complete ? const Color(0xFFB5E0BD) : const Color(0xFFF4A8A8),
        ),
        boxShadow: [
          BoxShadow(
            color: iconColor.withValues(alpha: 0.14),
            blurRadius: 14,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: iconColor,
              boxShadow: [
                BoxShadow(
                  color: iconColor.withValues(alpha: 0.4),
                  blurRadius: 10,
                ),
              ],
            ),
            child: Icon(
              complete ? Icons.check_rounded : Icons.priority_high_rounded,
              color: Colors.white,
              size: 22,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    color: accent,
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  message,
                  style: const TextStyle(
                    color: AppColors.navy,
                    fontSize: 12.5,
                    height: 1.3,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ResultList extends StatelessWidget {
  const _ResultList({required this.items});
  final List<ApdItem> items;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _kCardBorder),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
            blurRadius: 14,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        children: [
          for (var i = 0; i < items.length; i++) ...[
            _ResultRow(
              item: items[i],
              pengganti: _penggantiUntuk(items, items[i]),
            ),
            if (i != items.length - 1)
              Divider(
                height: 1,
                thickness: 1,
                indent: 16,
                endIndent: 16,
                color: AppColors.navy.withValues(alpha: 0.07),
              ),
          ],
        ],
      ),
    );
  }
}

class _ResultRow extends StatelessWidget {
  const _ResultRow({required this.item, this.pengganti});
  final ApdItem item;

  /// Jika diisi, APD ini tidak terdeteksi tapi dianggap terpenuhi karena
  /// APD pasangannya (kacamata <-> helm las) sudah terdeteksi.
  final String? pengganti;

  @override
  Widget build(BuildContext context) {
    final detected = item.isDetected;
    final terpenuhi = detected || pengganti != null;
    final color = terpenuhi ? _kGreenIcon : _kRed;

    final String label;
    if (detected) {
      label = item.confidenceCompact;
    } else if (pengganti != null) {
      // Kacamata tertutup helm las; sebaliknya helm las tidak wajib
      // kalau sudah pakai kacamata.
      label = item.id == 'kacamata' ? 'Tertutup $pengganti' : 'Tidak wajib';
    } else {
      label = 'Tidak terdeteksi';
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
      child: Row(
        children: [
          Container(
            width: 30,
            height: 30,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: color.withValues(alpha: 0.12),
              border: Border.all(color: color, width: 1.5),
            ),
            child: Icon(
              terpenuhi ? Icons.check : Icons.close,
              color: color,
              size: 17,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              item.name,
              style: const TextStyle(
                color: AppColors.navy,
                fontSize: 14,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
            decoration: BoxDecoration(
              color: terpenuhi ? _kGreenPill : _kRedPill,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              label,
              style: TextStyle(
                color: terpenuhi ? _kGreenDark : _kRedDark,
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Muncul pelan dari bawah, dengan jeda opsional.
class _FadeIn extends StatefulWidget {
  const _FadeIn({required this.child, this.delay = Duration.zero});

  final Widget child;
  final Duration delay;

  @override
  State<_FadeIn> createState() => _FadeInState();
}

class _FadeInState extends State<_FadeIn> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 420),
  );
  late final Animation<double> _curve = CurvedAnimation(
    parent: _c,
    curve: Curves.easeOutCubic,
  );

  @override
  void initState() {
    super.initState();
    Future.delayed(widget.delay, () {
      if (mounted) _c.forward();
    });
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _curve,
      child: SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0, 0.06),
          end: Offset.zero,
        ).animate(_curve),
        child: widget.child,
      ),
    );
  }
}