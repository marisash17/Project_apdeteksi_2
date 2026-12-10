"""Aturan status APD. Sama dengan forward_chaining.py / forward_chaining.dart."""


def hitung_status(
    apron: bool,
    sepatu: bool,
    sarung_tangan: bool,
    kacamata: bool,
    helm_las: bool,
) -> str:
    # Kacamata dan helm las saling menggantikan: salah satu sudah cukup.
    pelindung_mata = kacamata or helm_las
    if not pelindung_mata or not sarung_tangan:
        return "BAHAYA"
    if apron and sepatu:
        return "LENGKAP"
    return "PERINGATAN"
