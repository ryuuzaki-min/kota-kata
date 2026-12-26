# Kota Kata

Teka-teki silang berbahasa Indonesia di atas kota 3D. Permainan terbuka: tiap kata yang terisi mendirikan gedung, dan benar atau salah baru dinilai saat pemain menyerahkan jawabannya. Godot 4.7.2, GL Compatibility.

- `data/1.txt` sampai `4.txt`: bank soal per tingkat, format `JAWABAN|Pertanyaan`, kategori diawali `@`. Sesudah mengubah: `python3 alat/bank.py`.
- `skrip/penyusun.gd`: penyusun papan. `permainan.gd`: aturan dan simpanan. `kota.gd`, `kamera.gd`: tampilan 3D. `utama.gd`: antarmuka.
- `skrip/nilai.gd`: nilai huruf dan papan rekor di perangkat. Nilai kata tidak boleh tampil sebelum jawaban diserahkan.
- Uji: `godot --headless -s uji/susun.gd`, `uji/aturan.gd`, `alat/uji_layar.sh /tmp/foto 50 540x1140`, `python3 uji/web.py /tmp/foto`.
- Rakit web: `alat/rakit_web.sh`. APK: ekspor preset Android dengan kunci sendiri; kunci tidak pernah masuk repo.
