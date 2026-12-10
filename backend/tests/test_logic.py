from logic import hitung_status


def test_lengkap():
    assert hitung_status(True, True, True, False, True) == "LENGKAP"
    assert hitung_status(True, True, True, True, False) == "LENGKAP"


def test_bahaya_tanpa_sarung_tangan():
    assert hitung_status(True, True, False, True, True) == "BAHAYA"


def test_bahaya_tanpa_pelindung_mata():
    assert hitung_status(True, True, True, False, False) == "BAHAYA"


def test_peringatan_tanpa_apron_atau_sepatu():
    assert hitung_status(False, True, True, False, True) == "PERINGATAN"
    assert hitung_status(True, False, True, False, True) == "PERINGATAN"


def test_kosong_bahaya():
    assert hitung_status(False, False, False, False, False) == "BAHAYA"
