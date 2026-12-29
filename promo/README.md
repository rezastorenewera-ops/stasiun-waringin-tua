# Prolog Waringin Tua

## Ambang Interactive · Tiga Ketukan

[Film vertikal](https://github.com/rezzrlnmyy/stasiun-waringin-tua/raw/unduhan/Prolog-Ambang-Interactive.mp4) · [Sampul](https://github.com/rezzrlnmyy/stasiun-waringin-tua/raw/unduhan/Sampul-Ambang-Interactive.png) · [Logo studio](ambang.svg)

Ada jumpscare dan suara mendadak. Film dibuka dengan logo yang padam saat ketukan ketiga. Ambang pintu pada logo beralih ke ruang tunggu yang kosong. Dua ketukan berikutnya terdengar dari gagang telepon.

Empat sudut kamera baru direkam di Godot pada 810 × 1440. Untuk adegan mimpi buruk, `malam.gdshader` menggerakkan rahang dan mengubah tampilan wajah kepala stasiun hanya pada salinan untuk syuting. Film memakai adegan 3D, properti cetak, musik *Peron Malam* dan efek suara dari game.

### Sampul dari Godot

Kamera berada di antara rel, menghadap kepala stasiun dan sinyal merah. Gerbong, karakter, kabut dan hujan berasal dari adegan stasiun. Godot menggambar judul dengan Spectral dan Inter di lapisan terpisah. Pengaturan kamera dan lapisan judul hanya berlaku saat merekam sampul.

Untuk mendapatkan PNG 1080 × 1920, gunakan salinan game yang sudah diimpor sesuai langkah di bagian **Tiga Ketukan**. Cukup jalankan perintah berikut sesudah tahap impor, tanpa perlu merender film.

```bash
bash promo/sampul.sh "$work"
echo "$work/sampul/Sampul-Ambang-Interactive.png"
```

### Merender versi studio

Jalankan langkah render **Tiga Ketukan** di bawah dulu untuk memperoleh gambar stasiun dan meja. Dalam terminal yang sama jalankan perintah berikut. Pastikan juga font DejaVu Sans terpasang.

```bash
bash promo/ambang.sh "$work"
echo "$work/Prolog-Ambang-Interactive.mp4"
```

Untuk mengulang penyuntingan dengan hasil syuting yang sama, jalankan `bash promo/ambang.sh "$work" mix`. Untuk mengulang audio saja, pertahankan MP4 tanpa suara dan jalankan `python3 promo/ambang.py "$work/master" "$work/Prolog-Ambang-Interactive.mp4" sound`.

## Tiga Ketukan

Film vertikal baru untuk TikTok. Dua kali cepat, sekali pelan. Mbah Karsa dulu mengetuk seperti itu saat pulang kerja. Tujuh hari sesudah pemakaman, cucunya mendengar bunyi yang sama di stasiun.

Kamera bergerak mengikuti kaki dan bahu pemain, lalu mendekat ke meja telepon. Adegan stasiun memakai pencahayaan OpenGL versi 0.9.3. Sampul buku tahlil dan dua sisi karcis merupakan properti khusus film. Program `meja.cpp` menggambar adegan meja dengan proyeksi perspektif dan pergeseran fokus. Musik memakai potongan *Peron Malam* dari game. Semua efek suara berasal dari `game/audio`, termasuk [rekaman hujan](../game/audio/REKAMAN.md). Huruf tulisan tangan menggunakan [Caveat](https://github.com/google/fonts/tree/main/ofl/caveat) dengan [lisensi OFL](properti/OFL.txt).

### Render di Linux

Diperlukan Godot 4.8, Xvfb, Inkscape, ImageMagick, Fontconfig, Nimbus Roman, Nimbus Mono PS, g++ dengan C++17, Python 3 dan FFmpeg dengan libass serta libx264. Gunakan direktori kerja baru. Hasil render berupa MP4 H.264 1080 × 1920, 24 fps, AAC stereo. Gambar permainan direkam pada 630 × 1120 dan adegan meja pada 810 × 1440.

```bash
set -e
work=$(mktemp -d)
cp -a game "$work/game"
XDG_DATA_HOME="$work/data" godot --headless --path "$work/game" --import
bash promo/ketukan.sh "$work"
echo "$work/Prolog-Tiga-Ketukan.mp4"
```

Pengambilan dibagi tiga agar aksi menjawab telepon selalu dimulai dari posisi awal. Skrip `promo/sunting.py` memeriksa kelengkapan gambar dan dapat dijalankan terpisah untuk mengulang penyuntingan dari direktori `master`.

## Versi awal

Film pendek vertikal untuk TikTok. Gambar dibuat dari adegan 3D Godot, dengan sudut kamera khusus potret dan tanpa HUD. Siluet, animasi langkah dan gerakan tangan memakai karakter di dalam game. Bunyi ketukan, kereta dan telepon memakai efek yang sudah ada. Hujan memakai [dua rekaman lapangan](../game/audio/REKAMAN.md).

Untuk merender ulang, gunakan Godot 4.8, Python 3 dan FFmpeg dengan libass serta libx264. Dari akar repositori, buat salinan kerja yang sudah diimpor agar skrip perekaman tidak ikut paket rilis.

```sh
set -e
work=$(mktemp -d)
mkdir -p "$work/game" "$work/plates"
cp -a game/. "$work/game/"
cp promo/prolog.gd "$work/game/tests/"
export XDG_DATA_HOME="$work/profile"
godot --headless --path "$work/game" --import
for range in '0 4' '5 7'; do
    godot --path "$work/game" --windowed --resolution 720x1280 \
        --rendering-method gl_compatibility --audio-driver Dummy --fixed-fps 24 \
        res://lite/main.tscn -- prolog "$work/plates" $range
done
python3 promo/potong.py "$work/plates" "$work/Prolog-Waringin-Tua.mp4"
```

Layar perlu memuat jendela 720 × 1280. Di Linux tanpa layar fisik, awali perintah perekaman dengan `xvfb-run -a -s "-screen 0 720x1280x24"`. Hasil akhir memakai H.264 1080 × 1920 dengan audio stereo AAC dan teks bahasa Indonesia yang tertanam di gambar. Dua pengambilan terpisah mengatur ulang kondisi awal cahaya dan posisi tokoh sebelum adegan kantor.
