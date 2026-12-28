# Prolog Waringin Tua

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
