"""Evaluasi model + forward chaining pada data berlabel, hasilnya dibaca aplikasi Flutter.

Contoh (jalankan dari folder proyek Flutter):
  python tools/ekspor_evaluasi.py --model best.pt --data dataset5/data.yaml
"""
import argparse, glob, json, os

APD = ['helmet', 'glasses', 'gloves', 'apron', 'shoes']
LABELS = ['LENGKAP', 'PERINGATAN', 'BAHAYA']


def status(f):
    """Ringkasan keputusan aturan R1-R18."""
    if not {'helmet', 'glasses', 'gloves'} <= f:
        return 'BAHAYA'
    return 'LENGKAP' if {'apron', 'shoes'} <= f else 'PERINGATAN'


def bagi(a, b):
    return a / b if b else 0.0


def metrik(tp, fp, fn):
    p, r = bagi(tp, tp + fp), bagi(tp, tp + fn)
    return {'precision': p, 'recall': r, 'f1': bagi(2 * p * r, p + r)}


def rangkum(pasangan, split):
    """pasangan = list (set APD label asli, set APD hasil deteksi)."""
    n = len(pasangan)
    cm = [[0] * 3 for _ in range(3)]
    for gt, pred in pasangan:
        cm[LABELS.index(status(gt))][LABELS.index(status(pred))] += 1
    per_status = []
    for i, label in enumerate(LABELS):
        tp, kolom, baris = cm[i][i], sum(r[i] for r in cm), sum(cm[i])
        per_status.append({'kelas': label, **metrik(tp, kolom - tp, baris - tp), 'support': baris})
    per_apd = []
    for k in APD:
        tp = sum(k in g and k in p for g, p in pasangan)
        fp = sum(k not in g and k in p for g, p in pasangan)
        fn = sum(k in g and k not in p for g, p in pasangan)
        per_apd.append({'apd': k, 'akurasi': bagi(n - fp - fn, n), **metrik(tp, fp, fn)})
    ada = [m['f1'] for m in per_status if m['support']]
    return {
        'split': split,
        'jumlah_gambar': n,
        'label_status': LABELS,
        'confusion_matrix': cm,
        'akurasi': bagi(sum(cm[i][i] for i in range(3)), n),
        'macro_f1': bagi(sum(ada), len(ada)),
        'metrik_status': per_status,
        'metrik_apd': per_apd,
        'penyebaran': {
            'status': {m['kelas']: m['support'] for m in per_status},
            'apd': {k: sum(k in g for g, _ in pasangan) for k in APD},
        },
    }


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('--model', required=True)
    ap.add_argument('--data', required=True, help='data.yaml')
    ap.add_argument('--split', default='test', choices=['train', 'valid', 'test'])
    ap.add_argument('--conf', type=float, default=0.3, help='samakan dengan aplikasi')
    ap.add_argument('--imgsz', type=int, default=320, help='samakan dengan model aplikasi')
    ap.add_argument('--out', default='assets/evaluasi/evaluasi.json')
    a = ap.parse_args()

    import yaml
    from ultralytics import YOLO

    with open(a.data) as f:
        names = yaml.safe_load(f)['names']
    folder = os.path.join(os.path.dirname(os.path.abspath(a.data)), a.split)
    gambar = sorted(glob.glob(os.path.join(folder, 'images', '*')))
    if not gambar:
        raise SystemExit(f'Tidak ada gambar di {folder}/images')

    model = YOLO(a.model)
    pasangan = []
    for p in gambar:
        stem = os.path.splitext(os.path.basename(p))[0]
        label = os.path.join(folder, 'labels', stem + '.txt')
        gt = set()
        if os.path.exists(label):
            with open(label) as f:
                gt = {names[int(l.split()[0])] for l in f if l.strip()}
        r = model.predict(p, conf=a.conf, imgsz=a.imgsz, verbose=False)[0]
        # dicocokkan lewat NAMA kelas, jadi urutan kelas tidak berpengaruh
        pred = {r.names[int(c)] for c in r.boxes.cls}
        pasangan.append((gt, pred))

    asing = set().union(*(g | p for g, p in pasangan)) - set(APD)
    if asing:
        raise SystemExit(f'Nama kelas di luar 5 APD: {sorted(asing)}')

    os.makedirs(os.path.dirname(a.out) or '.', exist_ok=True)
    with open(a.out, 'w') as f:
        json.dump(rangkum(pasangan, a.split), f, indent=2)
    print('Tersimpan:', a.out)


if __name__ == '__main__':
    main()
