# Stasiun Waringin Tua

**[Unduh v0.9.4 · Langkah di Belakang](https://github.com/rezzrlnmyy/stasiun-waringin-tua/releases/tag/v0.9.4)** — Android arm64, Windows dan Linux x86-64. Edisi OpenGL ini memuat sepuluh bab, tiga akhir keluarga dan satu akhir lebih awal. Ada jumpscare dan suara keras.

[Tiga Ketukan · Prolog Ambang Interactive](https://github.com/rezzrlnmyy/stasiun-waringin-tua/raw/unduhan/Prolog-Ambang-Interactive.mp4) · [Poster](https://github.com/rezzrlnmyy/stasiun-waringin-tua/raw/unduhan/Sampul-Ambang-Interactive.png) · [Cara merekam adegan](promo/README.md)

Namamu Nayla. Di balik karcis KA 63, Mbah Karsa meninggalkan peringatan untuk cucunya. Malam ini kamu akan tahu kenapa Ibu melarangmu ke stasiun itu.

Di versi 0.9.4, karakter mengerem saat berbalik dari maju ke mundur. Setelah jeda atau adegan telepon, kamera melepaskan sisa geseran. Saat FPS terus rendah, pengaturan otomatis di HP merespons lebih awal.

Langkah di balik pintu tertutup terdengar lebih pelan. Jika terus dipancing ke titik yang sama, pengejar lebih cepat kembali mencari kamu.

Cahaya hangat di pintu masuk berganti dengan cahaya dingin di ruang tunggu. Sinar dari halaman masuk lewat tiga jendela dan menghilang saat listrik padam. Senter meredup dari dekat agar tulisan di dinding lebih mudah dibaca. Saat ponsel kewalahan, mode otomatis mengurangi kabut jendela secara bertahap.

Tujuh surat dari keluarga Ratih tersebar di Bab 4–10. Surat yang ditemukan bisa dibaca lagi lewat **Catatan**. Percakapan dengan Ibu dan halaman terakhir epilog dapat berubah sesuai penemuanmu.

Kamera lebih dekat ke bahu saat mendongak dan kembali ke posisi bermain setelah melewati pintu. Ada detail baru pada telepon putar dan sekring, hujan yang berubah mengikuti angin, serta [rekaman hujan lapangan](game/audio/REKAMAN.md). Permainan menyimpan cadangan checkpoint. Untuk Android, pasang langsung di atas 0.9.3 Uji. Pengguna 0.6.0 punya aplikasi dan simpanan terpisah. Lihat [panduan Android](android/BACA_DULU.txt).

Layar pembuka menampilkan peringatan tentang kilatan cahaya, suara keras dan kejutan. Di menu utama, dengarkan **Peron Malam**, musik instrumental orisinal yang dibuat dengan Sound dan dipadukan dengan efek kereta dari game. Volume musik dan hujan bisa diatur terpisah di **Pengaturan → Suara**.

Saat jeda, adegan tetap terlihat di balik menu. Pilih **Peta** untuk melihat posisi, arah hadap, dan jalur tertutup. Untuk langsung membuka peta saat bermain, tekan **M**, gunakan **Back** di gamepad atau ketuk ikon peta di samping tombol jeda. Percakapan menampilkan nama pembicara. Pikiran tokoh diapit tanda kurung. Keduanya tampil tanpa kotak latar. Atur ukuran dan posisi dialog di **Pengaturan → Teks**.

Peta tidak menandai tujuan atau benda kunci. Bunyi di sekitar dan catatan yang tercecer menjadi bagian dari penyelidikan. Kunci angka bisa dicoba begitu ditemukan. Mulai Bab 4, umpan suara tersedia lewat **Q**, **R3**, atau ikon gelombang. Pemain yang sudah tamat di versi lama bisa membuka **Pilih bab → Karbon Biru**.

**Durasi.** Target desain untuk permainan pertama sekitar tiga jam melalui jalur panjang. Waktu sebenarnya belum diukur dengan pemain baru. Kredit menampilkan waktu main sejak awal atau sejak checkpoint versi lama, termasuk membaca dan memecahkan teka-teki. Waktu jeda tidak dihitung.

[Lihat cuplikan permainan, menu dan peta](https://github.com/rezzrlnmyy/stasiun-waringin-tua/tree/unduhan#benang-merah)

> **Status:** the project is being turned into a horror game, in `game/` (see [The game](#the-game)). One source, three builds:
> [`android/`](android), [`linux/`](linux) and [`windows/`](windows) each hold that platform's build script and player notes.
> The rest of this page describes the film it started from.

A 31-second third-person gameplay reveal in one uncut shot. At night, an explorer walks through the rain into an abandoned
Indonesian station, stops at a dark doorway, raises a flashlight, thumbs the switch and finds that someone is already inside.
Then the battery fails. When the light comes back, he is not where he was.

| | |
|---|---|
| `output/stasiun_reveal_1080p30.mp4` | the clip: one continuous shot, 1920 x 1080, 30 fps, 31.0 s, 930 frames |
| `godot/` | Godot 4.8 project (Forward+). Open it and press Play. |
| `blender/stasiun_scene.blend` | editable scene for Blender 5.x: station, rig with baked action, cloth caches, lamps, camera |
| `blender/*.py`, `tools/` | everything that generated the two, stage by stage |

## The game

Third person horror, ten chapters and an epilogue, with four outcomes. The whole story (in Indonesian) is in [`CERITA.md`](CERITA.md). The light picture (OpenGL, `game/lite/`, the one the APK uses)
has all of it: the station, night train KA 63, the river Kali Lawang, and the station again at dawn. The film picture (Forward+) still has the platform and the waiting hall only.
Both use the film's meshes, textures, cloth and walk. Open `game/` in Godot 4.8 and press Play. **WASD** and mouse to walk and look, **F** flashlight,
**E** use, **Q** throw a decoy during later hunts, **R** shake the flashlight, **Shift** walk faster, **M** map, **Esc** menu (picture quality, mouse, volume), **F3** frame counter; gamepads work too.

| | |
|---|---|
| `game/player/player.gd` | blends the clips cut from the performance, aims the flashlight, drapes the matching cloth folds |
| `game/player/camera_rig.gd` | the film's framing, with walls taken into account |
| `game/world/station.gd`, `game/master/master.gd` | lamps, puddle mirror, and the station master |
| `game/core/game.gd` | order of events within a frame |
| `game/core/bab.gd` | what every chapter shares: things to use, checkpoints, being caught, the way on to the next chapter |
| `game/core/chapter.gd`, `bab2.gd`, `bab3.gd`, `penutup.gd`, `buruk.gd` | the opening three chapters, the epilogue and the early ending |
| `game/master/master.gd`, `penelepon.gd` | who stands still in the light, and who comes to it |
| `game/core/arsip.gd`, `warisan.gd`, `sandi.gd`, `game/ui/sandi.gd` | chapters 4–10, witness accounts, branching decisions, puzzle logic and controls |
| `game/tests/` | `tamat`, `tamat2`, `tamat3`, `tamat4` play the chapters to the last word, `putar` photographs scenes that play by themselves, `walkbot` checks walking, light, camera and menus, `shots` takes stills, `clip` records a played stretch |

    python3 blender/g01_clips.py && python3 blender/g02_rooms.py       # clips with their folds; gate and collision
    GAME=1 python3 blender/s12_gi.py                                   # bounced light, with the gate in place
    python3 blender/g05_export.py && python3 blender/g06_sound.py      # buffers and sounds
    tools/game_assets.sh && tools/build_game.sh                        # the film's textures, then the scenes
    godot --headless --path game -- walkbot                            # checks; exits with 1 if one fails
    python3 blender/g03_chapter.py && python3 blender/g08_sound_chapter.py    # the other rooms, everything that moves, their sounds
    LIGHT=1 tools/lite_all.sh tex                                      # baked light and buffers for the light picture, then its scenes
    python3 blender/s14_penumpang.py && python3 blender/h11_tanda.py   # the passengers and the Caller; signs of chapters two and three
    python3 blender/g04_kereta.py && python3 blender/h10_dunia.py kereta 1.0 && tools/build_dunia.sh kereta 2 1      # the train, its light, its scene
    python3 blender/g05_kali.py && python3 blender/h10_dunia.py kali 1.0 && tools/build_dunia.sh kali 3 2            # the river, the same way
    tools/tamat.sh                                                     # a bot plays chapter one, its parts at the same time
    SCENE=bab2 BOT=tamat2 tools/tamat.sh; SCENE=bab3 BOT=tamat3 tools/tamat.sh; SCENE=penutup BOT=tamat4 PARTS=1 tools/tamat.sh; SCENE=buruk BOT=tamat4 PARTS=1 tools/tamat.sh
    LITE=1 tools/test_game.sh                                          # the light picture (OpenGL), used on Android and old GPUs, with touch controls
    python3 blender/g12_foley.py                                       # receiver, coupling, glass and pencil sounds
    python3 blender/g11_ketuk.py                                       # window knocks and carriage door impact
    godot --headless --path game --rendering-method gl_compatibility res://lite/main.tscn -- ruang
    linux/buat.sh && windows/buat.sh                                  # both renderers, in <platform>/hasil
    godot --headless --path game --rendering-method gl_compatibility res://lite/main.tscn -- telepon  # receiver, map and subtitle checks
    RINGAN=1 linux/buat.sh && RINGAN=1 windows/buat.sh                 # OpenGL story packages only
    tools/uji_rilis.sh                                                 # isolated OpenGL regression tests after import, needs Xvfb
    UJI_APK=1 android/buat.sh                                         # separate Android installation. See android/BACA_DULU.txt for signing

For a visual check, run the following in a graphical session. The two wall shots face the window next to the notice. The ticket sequence includes a jumpscare.

The lighting check captures eight stills, including a dark hall with and without yard lighting. The optional `gerak` argument adds a 72-frame camera sweep through the doorway towards the windows.

    mkdir -p work/stills
    godot --path game --rendering-method gl_compatibility --fixed-fps 60 res://lite/main.tscn -- cahaya "$PWD/work/stills" gerak
    godot --path game --rendering-method gl_compatibility res://lite/main.tscn -- shots "$PWD/work/stills" tembok tembok2
    godot --path game --rendering-method gl_compatibility --fixed-fps 60 res://lite/bab2.tscn -- putar "$PWD/work/stills" karcis 4.8,5.3,5.7,6.1

The only frame rate measured on a real device so far: version 0.2.0 on a phone with a Mali-G57 MC2, mode "Sedang", 45 frames a second, lowest 40.

## Godot project

The first open imports the textures and takes a while. Controls: **R** restart, **Space** pause, **C** free look (drag with
the left mouse button), **Esc** quit.

- `main.tscn` is generated by `tools/build_scene.gd`; edit the scene directly, or edit the script and run `tools/build_godot.sh`.
- `scripts/director.gd` owns time: the performance track, the failing door lamp (`DOOR`), the flashlight's switch and battery
  (`CELL`), where the station master stands, focus, and film capture. Shot time runs from -6.5 s to 24.5 s; 0 is where the first,
  12-second version of the shot began.
- `shaders/` holds wet floors with planar reflections, wet cloth with the simulated folds, rain, drips, splashes, mist and the grade.

## How the original gameplay clip was made

Every frame of the original gameplay clip comes from the Godot project itself. The machine it was made on has no
graphics card, so the engine ran on the processor and wrote the frames to disk, slower than real time. Each delivered
frame is the average of six engine frames spread over half a frame of time, which gives true motion blur and clean
edges. Playing the project live shows single engine frames, so edges and rain look a little crisper and noisier than in the clip.
**The frame rate on a real graphics card has not been measured.**

    tools/final.sh  OUTDIR RAWDIR 6                         # 930 frames
    tools/encode.sh OUTDIR output/stasiun_reveal_1080p30.mp4

## The performance

The motion is authored in Python (`blender/s03_anim.py`), not motion-captured: a gait model with planted feet, pelvis and
shoulder counter-rotation, a braking step, a weight shift, then a solved arm with joint limits. After the reveal come the shaken
flashlight, two more presses of the switch, a cautious step in and a recoil. The hand grips a real
flashlight model; the light is parented to the lens. `tools/check_anim.py` measures foot slip, joint limits, grip drift and beam
alignment. Jacket and trousers are simulated on top of the skeleton (`blender/cloth.cpp`).

## Blender scene

Keep `blender/` and `godot/` side by side: the scene links textures from `../godot/textures` and cloth from `blender/cache`.
`tools/check_blend.py` compares every explorer vertex in the scene with the engine data. The lamps are matched to Godot by eye, and rain,
splashes and drifting mist exist only in Godot, so a Cycles render will not look identical to the clip.

## Sources

Original for this project: station, train, props, signs, clothing patterns, pack, flashlight, animation, cloth and light solvers,
shaders, and the entire soundtrack (synthesised, no samples or music). The place is fictional.

Public domain (CC0) inputs: the body and head base mesh from MakeHuman/MPFB, and surface scans from Poly Haven (floors, plaster, rust,
planks, gravel, fabric). Sign lettering is set in Inter (SIL Open Font License); the film contains only rendered images of it; the game includes the font with its licence in `game/ui/fonts/`.

## Rebuilding from scratch

The scripts run in numeric order and pass intermediate files through `work/`. `s01_body.py` expects the MPFB data at the path
named at the top of that file.

## Restoring what is not in the repository

Large files that scripts can rebuild are left out (`.gitignore`): the simulated cloth, the Blender cloth caches and the original scans.

    tools/fetch_sources.sh                      # surface scans
    python3 tools/pack_shot12.py unpack         # finished cloth of seconds 0-12, stored compressed
    python3 blender/s05_cloth.py pants          # then:
    tools/rebuild_motion.sh

The rendered film frames are not in the repository either. The 31-second render is paused (119 of 930 frames done);
`tools/final.sh` renders them again.
