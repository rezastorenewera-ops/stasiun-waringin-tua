extends RefCounted
## IDs 4 and 5 stay reserved for saves from the original two endings.
## Each investigation has a pair of independent sources and a destination.
## The operator needs both sources, but may visit them in either order.
const WHY := {}
const CAUGHT := ["Ada yang menarik karcismu dari belakang.", "Satu kursi belum terisi.", "Bunyi pelubang karcis. Lalu gelap."]
const FIRST := "Periksa peta. Simbol berlian menunjukkan berkas yang belum kubuka."
const NAMES := {6:"Karbon Biru",7:"Kamar Tiga",8:"Suara di Kawat",9:"Anak di Loket",10:"Kereta Pos",11:"Jaga Malam",12:"Atas Nama Siapa"}
const AREAS := {6:1,7:2,8:3,9:1,10:2,11:3,12:1}
const OPEN := {
	6:["KA 63 kembali. Semua pintunya masih terkunci.\nDi balik kaca ada anak kecil membawa kotak jahit merah.",
		"Di rumah, Ibu masih menyimpan kotak yang sama.\nDi tutupnya ada goresan namanya. Ratih."],
	7:["Ibu selalu bilang, malam itu dia tidur di rumah.\nDi lutut Karsa ada anak enam tahun. Namanya tak masuk daftar."],
	8:["Di ujung rekaman terdengar dua suara Darmin.\nYang pertama kehabisan napas. Yang kedua tidak pernah menarik napas."],
	9:["31 Agustus 1974. Empat menit sebelum tengah malam.\nDi laci loket ada anak kecil yang takut batuk."],
	10:["Ada satu gerbong yang tak tercatat di jadwal.\nDi sinilah surat-surat yang tak pernah sampai disimpan."],
	11:["Jam di gardu sudah bergerak.\nTinggal satu salinan perjanjian yang belum ditemukan."],
	12:["04.06. Kereta kembali ke peron yang sama.\nKali ini ada seseorang di seberang telepon yang mau menunggu."]}
const EPILOG := {
	0:["Pagi itu, kamu membawa buku dinas ke kantor koran.","Di bawah tulisanmu muncul sebaris tinta basah.\n“Terima kasih sudah menggantikan saya malam ini.”\nSuroyo"],
	1:["Koran pagi itu memuat nama Karsa.\nUntuk pertama kalinya, di sebelah nama Suroyo tertulis “tidak bersalah”.","Ibu melepas foto Mbah dari dinding.\nMalamnya, dari gardu kosong, terdengar dua ketukan cepat. Satu pelan.","Ibu mengangkat tangan, lalu menurunkannya lagi.\nKali ini pintu itu tidak dibuka."],
	2:["Kamera itu sampai di rumah. Kamu tidak.\nDi halaman terakhir buku dinas, tulisanmu terus berulang.","“04.12. Semua penumpang sudah turun. Saya masih menunggu.”","Setiap malam Ibu datang membawa dua bungkus nasi.\nPaginya, satu sudah kosong."],
	3:["Tiga saksi. Tiga salinan. Tak satu pun memuat persetujuanmu.\nUntuk pertama kalinya, nomor 63 dibiarkan kosong.","Ibu menyerahkan rekaman itu ke redaksi sendiri.\nDi rumah, kalian memasang kembali foto Mbah.","Dua ketukan cepat. Satu pelan.\nKali ini dari dalam rumah. Ibu sedang mengajari anak tetangga menjahit."]}
const ENDINGS := ["Dinas Selesai","Nama di Koran","Penjaga Baru","Pintu Rumah"]
const DECISIONS := {
	7:["Simpan pita sebagai bukti", "Putar sampai habis untuk Ibu"],
	9:["Simpan cetakan jempol Ratih", "Kembalikan ke kotak jahit"],
	11:["Bawa lembar asli Darmin", "Kuburkan di bawah lentera"],
	12:["Karsa harus bertanggung jawab", "Aku yang akan berjaga", "Batalkan perjanjian dengan tiga bukti"]}
const EVIDENCE := {7:"Pita Ratih",9:"Cap jempol anak",11:"Lembar Darmin"}
# destination, case, alarm, sources, instrument, result
# Instruments: lock, chronological chain, relay board, winding circuit, deduction, choice.
const FILES := {
6:[
["loket","Laci barang hilang",0,[["hall_s","Daftar titipan","Nomor laci selalu diawali nomor jalur. Malam itu KA 63 ditahan di jalur dua."],["kantor_m","Robekan kuitansi","Angka berikutnya nomor karcis anak. Cap terbalik di kaca. Pada kertas karbon angkanya terbaca 017."]],["kode","Buka laci dengan jalur dan tiga angka karcis.","2017","Letakkan angka jalur di depan 017."],"Sehelai karbon biru menempel pada kain. Ada nama Ibu."],
["gudang_s","Listrik cadangan",1,[["lorong","Trafo","Tombol tengah terhubung ke empat lampu di sampingnya. Tidak ada sambungan diagonal."],["peron_m","Tanda di tiang","Waktu listrik putus, Ratih digendong keluar kereta. Di foto, lengan yang menggendongnya memakai seragam abu-abu."]],["relai","Nyalakan seluruh lampu loket.",3,71],"Lampu menyala. Di kaca ada bekas telapak anak dari dalam."],
["kantor_p","Urutan dinas",0,[["gudang_e","Jurnal teknisi","23.35 kabel putus. 23.41 kereta tiba. Enam menit kemudian peluit dari peron. Saya tidak melihat siapa yang meniupnya."],["tanda","Kuitansi basah","23.44 tas anak masuk loket. 23.50 kunci diserahkan kepada petugas malam."]],["urut","Susun kejadian dari yang paling awal.",["Kabel putus","Kereta tiba","Tas dititipkan","Peluit berbunyi","Kunci diserahkan"],"Bandingkan waktu pada kuitansi dan jurnal."],"Tas masuk tiga menit sebelum peluit. Mbah punya waktu untuk kembali."],
["hall_u","Kantong pos",1,[["loket_m","Formulir biru","Petugas loket bernama Lastri. Di kolom penerima tertulis satu huruf L. Tanda tangan Karsa ada di kolom penyerah."],["peron_u","Buku saku","Suroyo di peron, Darmin di gardu. Hanya petugas loket yang punya kunci laci."]],["saksi","Siapa yang menerima titipan Karsa?",["Darmin","Lastri","Suroyo"],1,"Cari pemegang kunci laci."],"Lastri menyimpan karcis anak itu di dalam bungkus benang."],
["gerbong_m","Jalur pengantar",1,[["tangga","Label pengiriman","Kamar tiga. Atas nama Ratih. Isi satu kaset tanpa kotak."],["rel_n","Sepotong peta","Kabel dari loket masuk ke kereta melalui tangga. Jalurnya harus sampai ke setiap terminal."]],["jalur","Sambungkan jalur pos ke gerbong.",4,63],"Suara Ibu waktu kecil terdengar dari pengeras suara. “Pak, tanganmu berdarah.”"]],
7:[
["m2","Pintu restorasi",0,[["t3","Tiket makan","Ada enam cap bulat dan dua cap tambahan untuk anak yang makan gratis."],["t5","Nota dapur","Masukkan jumlah seluruh cap, lalu nomor kamar dalam dua angka. Kunci ini milik penghuni kamar tiga."]],["kode","Buka kotak bekal Ratih.","803","Hitung semua cap. Nomor kamarnya 03."],"Di balik tutup bekal ada tanggal lahir Ibu. Dia benar-benar ikut."],
["k3","Perekam saku",2,[["d1","Bungkusan gula","Baterai perekam dibungkus kertas gula agar tidak beradu saat orang berjalan."],["k1m","Meja kondektur","Tutup belakang perekam dicongkel dengan mata pelubang karcis. Lampu rekamnya masih hidup."]],["jalur","Hubungkan penguat suara ke kepala pita.",4,147],"Ratih berbisik, “Kalau aku turun, kursiku buat siapa?”"],
["e1","Pemeriksaan saksi",2,[["s5","Cerita penumpang","Anak itu melewati restorasi sebelum kami mendengar rem. Saya menjatuhkan cangkir tepat sesudah rem."],["k2","Kaset sisi A","Sesudah suara pecahan, Lastri memanggil Ratih. Tepat sebelum anak itu lewat terdengar kunci diputar."]],["urut","Urutkan lima suara di rekaman.",["Kunci","Langkah anak","Rem","Cangkir pecah","Lastri memanggil"],"Rem memisahkan langkah anak dari pecahan cangkir."],"Saat kunci berputar, suara ketukan Mbah sudah ada di dalam kamar."],
["d2","Sekring perekam",2,[["k4","Dinding kamar","Empat baut tutup perekam tertinggal di atas bantal. Semuanya berkarat kecuali satu."],["m0","Jadwal siaran","Saluran empat tidak menyiarkan apa pun setelah tengah malam. Namun jarumnya masih bergerak."]],["relai","Pulihkan saluran empat.",4,177],"Dua orang memanggil Ibu dengan panggilan yang sama. Salah satunya tak pernah menarik napas."],
["k3","Suara Ratih",0,[["t1","Peringatan teknisi","Jika digulung sampai ujung, pita otomatis terhapus. Cabut sekarang untuk menyimpan suara sebagai bukti."],["m9","Catatan Ratih dewasa","Aku ingin sekali mendengar Bapak memanggilku sekali lagi. Kalau kau memilih memutarnya, jangan sisakan bagian terakhir."]],["pilih","Pita ini hanya bisa diputar sekali. Menyimpannya menjaga kesaksian Ratih."],"Ada suara lain di bawah suara Mbah. Darmin menyebut sebuah nomor sambungan."]],
8:[
["h2","Nomor gardu",0,[["r2","Tiang kawat","Nomor sambungan adalah jam dan menit panggilan pertama ketika jembatan putus."],["j0","Jam pengawas","Jarum jam berhenti di 23.35. Saat itu Darmin sempat berteriak dua kata sebelum sambungan mati."]],["kode","Hubungi penjaga jembatan.","2335","Gunakan format 24 jam tanpa titik."],"“Saya dengar anak itu menangis. Saya masih di sini.”"],
["b1","Kotak lintas",2,[["h0","Sepatu kiri","Air mengalir keluar sepatu meski dibalik. Di solnya ada potongan tembaga."],["j1","Isolator","Kabel timur terputus rapi. Bekas gigi tangnya sama dengan tang karcis di kereta."]],["jalur","Alihkan panggilan lewat kabel barat.",5,304],"Kabel putus karena dipotong. Seseorang mencoba menghentikan suara palsu."],
["ujung","Dua Darmin",2,[["b0","Pita gardu","Panggilan pertama diselingi batuk dan bunyi air. Di panggilan kedua, kalimat yang sama terulang tanpa jeda."],["c1","Balok patah","Di ujung kalimat pertama, Darmin menjatuhkan lentera. Di kalimat kedua tak ada bunyi lentera."]],["saksi","Suara mana yang berasal dari atas jembatan?",["Yang mengulang kata","Yang mengaku aman","Yang diselingi batuk"],2,"Lentera jatuh saat panggilan pertama."],"Darmin memotong kawat dengan tang yang dipinjamnya dari Karsa."],
["wesel","Baterai sinyal",2,[["j2","Lentera tua","Ada secarik kertas dalam minyak. “Hanya kawatnya yang bisa saya putus. Janji Bapak itu urusan lain.”"],["r3","Peti porselen","Kerusakan pada rangkaian ini memadamkan lampu di gardu. Cahaya di ujung jembatan ternyata berasal dari tempat lain."]],["relai","Hidupkan lampu peringatan di wesel.",4,246],"Di tanah muncul jejak kaki kecil menuju gardu."],
["h2","Saluran pulang",0,[["r0","Buku perjalanan","Darmin melihat KA 63 setelah jembatan putus. Karsa turun sesudah kereta berhenti."],["r4","Gagang retak","Sesudah Karsa turun, Ratih dibawa ke loket. Baru setelah mendengar tiruan suaranya, Darmin memotong kabel. Tiruan itu datang setelah Ratih aman."]],["urut","Pisahkan ingatan Darmin dari suara palsu.",["Jembatan putus","KA 63 berhenti","Karsa turun","Ratih di loket","Suara palsu","Kawat dipotong"],"Yang terakhir adalah usaha Darmin memutus sambungan."],"“Cari Lastri. Dia melihat siapa yang memegang tangan anak itu.”"]],
9:[
["kantor_m","Arsip pegawai",0,[["hall_t","Stempel pegawai","Lastri mendapat nomor 41. Suroyo mendapat 26. Karsa tidak terdaftar sebagai petugas stasiun."],["gudang_p","Buku gaji","Buka arsip dengan nomor penerima titipan diikuti nomor kepala stasiun."]],["kode","Temukan berkas pemegang kunci.","4126","Lastri lebih dulu, lalu Suroyo."],"Di arsip, nama Lastri sudah dihapus. Lekukan hurufnya masih terasa."],
["loket","Laci jahit",1,[["peron_k","Jarum patah","Ratih menusuk jarinya waktu bersembunyi. Ada bekas darah di benang putih."],["hall_m","Kain putih","Sebuah jahitan membentuk jalur yang sama dengan diagram pada kunci listrik loket."]],["jalur","Ikuti jahitan menuju kunci kedua.",5,479],"Di bawah laci ada formulir penyerahan satu giliran jaga."],
["gudang_s","Cap jempol",1,[["lorong_k","Kaca pembesar","Sidik jari pada lembar pertama lebarnya enam milimeter. Di kanan ada luka tusuk jarum."],["kantor_b","Catatan Lastri","Jempol Karsa delapan belas milimeter. Tangan Suroyo tak pernah menyentuh kertas. Ratih menangis saat jarinya ditekan."]],["saksi","Cap siapa yang dipakai sebagai persetujuan?",["Ratih","Karsa","Lastri"],0,"Bekas jarum ada pada jari anak yang bersembunyi."],"Karsa menuntun jari Ibu. Dia belum bisa menulis namanya sendiri."],
["peron_m","Pengeras suara",1,[["loket_m","Boks saklar","Waktu listrik mati, Lastri berteriak memanggil kepala stasiun. Tak ada yang datang."],["gudang_e","Sekring porselen","Di balik sekring, sebuah kalimat ditulis dengan kuku. “Yang pertama lahir setelah anak ini.”"]],["relai","Pulihkan saluran pengumuman peron.",4,392],"Nama yang dijanjikan Mbah belum ada malam itu. Nama itu milikku."],
["kantor_p","Kotak benang",0,[["tanda","Surat Ibu","Kalau kau menemukan kotak merah itu, taruh kembali semua isinya. Aku ingin mengingat Bapak sebagai orang yang menggendongku."],["hall_n","Salinan Lastri","Cap ini satu-satunya bukti bahwa anak itu belum cukup umur untuk menyetujui perjanjian."]],["pilih","Ibu meminta kotaknya kembali utuh. Menyimpan cetakan memberi bukti kedua."],"Lastri mengirim salinan lain lewat kereta pos. Alamatnya rumah kita."]],
10:[
["d1","Karung surat",2,[["k3","Nomor kiriman","Kiriman Lastri diberangkatkan pada tanggal 31. Bulannya Agustus. Tidak pernah sampai ke alamat tujuan."],["s0","Buku pos","Kunci karung menggunakan bulan lalu hari. Tulis masing-masing dalam dua kotak."]],["kode","Buka kiriman yang tak pernah tiba.","0831","Agustus bulan kedelapan, diikuti tanggal 31."],"Tujuh surat, semuanya dibuka dan direkatkan kembali."],
["t5","Rute surat",2,[["m1","Stempel ungu","Surat dari loket melewati dapur lalu dipindahkan ke kamar kondektur sebelum sampai di lokomotif."],["t2","Catatan penyortir","Setelah lokomotif, tas diserahkan ke petugas jembatan. Dari sana langsung ke rumah tujuan."]],["urut","Susun perjalanan surat Lastri.",["Loket","Dapur","Kamar kondektur","Lokomotif","Gardu","Rumah"],"Gardu jembatan merupakan persinggahan terakhir."],"Ada bekas lem di meja kondektur. Mbah sendiri yang membuka suratnya."],
["k4","Mesin salin",2,[["m9","Catatan tukang pos","Seorang laki-laki membeli amplop kosong yang sama setiap tahun. Selalu tanggal 31 Agustus."],["k2","Kertas karbon","Pada lembar paling bawah ada satu kalimat yang dicoba berulang-ulang. “Ratih, Bapak tidak tahu cara membetulkannya.”"]],["jalur","Sambungkan roda penyalin surat.",5,597],"Dalam tiap amplop kosong ada upah satu malam. Uangnya tak pernah diambil."],
["e2","Satu giliran",2,[["k1","Daftar jaga","Giliran yang diberikan tanpa persetujuan hanya sah jika tak ada saksi yang berani menentang."],["s4","Nota pembayaran","Penjaga menerima nama, bukan uang. Penyerah boleh menggantikan pewaris jika namanya diumumkan di depan umum."]],["saksi","Apa yang bisa memindahkan utang kembali kepada Karsa?",["Uang lima puluh tahun","Nama Karsa diumumkan","Membuang karcis"],1,"Baca syarat di bawah nota pembayaran."],"Mbah bisa menggantikanku. Syaratnya, semua orang tahu perbuatannya."],
["t1","Siaran terakhir",2,[["d2","Mikrofon","Kabel disembunyikan di bawah timbangan dapur. Ada sobekan surat dari Darmin."],["t4","Sampul kosong","“Saya bisa jadi saksi kedua. Cari lembar saya sebelum lentera padam.”"]],["relai","Sambungkan ruang masinis ke gardu.",5,510],"“Kau anak Ratih? Saya menunggu sejak dia masih sekecil itu.”"]],
11:[
["b0","Besi penanda",2,[["j0","Peta tiang","Pakai angka jarak ceruk timur, kemudian ceruk barat. Abaikan pecahan meter."],["b1","Daftar inspeksi","Ceruk timur 40 meter. Ceruk barat 49,8 meter. Ujung patahan 56 meter."]],["kode","Buka selongsong di ceruk barat.","4049","Urutkan timur, barat. Bulatkan ke bawah."],"Darmin menyimpan kunci di sini agar peniru suaranya tak bisa mengambilnya."],
["h2","Buku panggilan",2,[["ujung","Kabel bumi","Serabut terakhir masih tertanam di bantalan. Ada warna biru di bawah kuku orang yang mencabutnya."],["r4","Potongan mikrofon","Warna yang sama dengan karbon di kuitansi. Darmin menyalin pembicaraan sebelum memutus kawat."]],["jalur","Sambungkan saluran pemeriksa.",5,801],"“Atas nama siapa?” Suara Mbah menjawab begitu pelan hingga hampir hilang."],
["j1","Kata terakhir",2,[["wesel","Transkrip Lastri","Karsa menjawab sebelum penyerahan. Ratih batuk sesudah jarinya dicap. Lastri menarik kertas sesudah batuk."],["r1","Rekaman cadangan","Pertanyaan mendahului jawaban. Sesudah Lastri menarik kertas, Darmin memutus kawat."]],["urut","Pulihkan urutan percakapan.",["Pertanyaan","Karsa menjawab","Cap jempol","Ratih batuk","Kertas ditarik","Kawat putus"],"Cap jempol adalah penyerahan yang dimaksud Lastri."],"“Anak pertamanya. Asal yang ini boleh pulang.”"],
["ujung","Lampu penjaga",2,[["c1","Kartu perawatan","Padamkan sinyal palsu dengan menyalakan semua titik pemeriksaan. Jangan percaya urutan yang dibisikkan."],["j3","Kunci kecil","Lilin di dalam lentera padam sejak lama. Yang masih menyala adalah nama penjaganya."]],["relai","Bebaskan sisa suara Darmin.",5,919],"“Setiap kali orang membaca lembar itu, saya mendengar sungai lagi.”"],
["r2","Permintaan Darmin",0,[["b1","Lembar asli","Ada tiga tanda. Rekaman Ratih, cap jarinya dan kesaksian saya. Bawa ketiganya agar tak ada yang diwarisi."],["h0","Kain kafan","Jika lembar itu dikubur, Darmin tak perlu lagi mendengar detik-detik terakhirnya. Tak akan ada salinan lain."]],["pilih","Bawa lembar terakhir atau biarkan Darmin beristirahat sekarang."],"Peluit terdengar dari rumah. Sudah waktunya menelepon Ibu."]],
12:[
["kantor_m","Nomor rumah",0,[["loket","Buku alamat","Nomor rumah dimulai dengan usia Ratih saat itu, ditulis dua angka. Enam tahun."],["peron_s","Amplop Ibu","Dua angka sisanya adalah nomor kursi yang tak boleh ditempati."]],["kode","Putar nomor rumah Ratih.","0663","Usia anak lalu nomor kursi Mbah."],"“Nak? Sudah lama Ibu menunggu kamu menelepon.”"],
["gudang_m","Penguat peron",1,[["hall_u","Pengumuman","Kepala stasiun bisa menahan kereta. Hanya orang yang mewarisi nama bisa membatalkan giliran jaga."],["lorong_l","Catatan pengganti","Suroyo sudah bekerja lebih dari lima puluh tahun tanpa satu malam pun pulang."]],["jalur","Sambungkan loket, gardu, dan peron.",5,963],"Pak Suroyo melepas topinya. Rambutnya putih semua."],
["gerbong_k","Tanda tangan",1,[["tangga","Surat pernyataan","Jika pewaris membubuhkan nama sendiri, keluarganya dapat pulang tanpa pernah tahu alasan dia tertinggal."],["rel_a","Jadwal gerbong","Satu giliran berarti setiap malam sampai pengganti berikutnya ditemukan."]],["saksi","Apa akibatnya jika kau menulis namamu?",["Hanya semalam di sini","Karsa menggantikanmu","Berjaga tanpa batas"],2,"Satu giliran tidak berakhir ketika hari terang."],"Ibu tahu. Bertahun-tahun, dia menyimpan satu kunci rumah di bawah pot."],
["hall_s","Papan nama",1,[["gerbong_a","Daftar turun","Enam puluh dua nama sudah dicentang. Tinggal ruang kosong di bawah garis terakhir."],["hall_n","Papan pengawas","Mesin tak bisa memilih nama. Suara di seberang tak boleh memilih untukmu."]],["relai","Nyalakan semua lampu tanda turun.",5,1023],"Pintu kereta membuka satu per satu. Seseorang meletakkan topi merah di meja."],
["kantor_p","Nama terakhir",0,[["loket_m","Ratih","“Bapak menyelamatkan Ibu. Tapi kamu juga anak seseorang. Ibu tak akan memintamu menggantikan siapa pun.”"],["tanda","Suroyo","“Umumkan nama Karsa dan ia yang berjaga. Tulis namamu jika hendak tinggal. Tunjukkan tiga bukti untuk menghapus janji itu.”"]],["pilih","Siapa yang menanggung janji Karsa? Keputusan ini mengakhiri penyelidikan."],"Pena menyentuh kertas. Untuk pertama kalinya, jam bergerak melewati 04.11."]]}

const FAREWELL := {
	7:"Pita putus sesudah kata terakhir. Ibu sempat mendengar Mbah menyanyikan namanya.",
	9:"Kumasukkan cetakan itu ke kotak jahit. Untuk sekali ini, biar Ibu yang menyimpan kuncinya.",
	11:"Kutanam kertas itu di bawah lentera. Suara sungai hilang. Darmin bisa tidur."}

static func count_proof(proof: Dictionary) -> int:
	var total := 0
	for id in EVIDENCE:
		if proof.get(str(id),false): total += 1
	return total

static func choices(id: int, proof: Dictionary) -> Array:
	if id == 12 and count_proof(proof) < 3: return DECISIONS[id].slice(0,2)
	return DECISIONS.get(id,[])

# A reel plays out in the world halfway through each investigation. The
# position of the next sound is also marked on the map for silent play.
# location, interaction, condition, sound, voice, words
const REELS := {
	6:[
		["peron_u","Padamkan lampu peron","saklar","saklar","Lastri","Pak, anakmu masih di ruang tunggu."],
		["hall_m","Cari anak di bawah bangku","gelap","ketuk","Ratih kecil","Bapak bilang kalau aku diam, keretanya pergi."],
		["gudang","Hidupkan genset","saklar","genset_hidup","Lastri","Itu bukan suara bapakmu. Dia masih di loket, Nak."]],
	7:[
		["k3","Ambil kaleng film","biasa","ambil","Karsa","Pegang yang erat. Jangan sampai tutupnya lepas."],
		["d1","Cuci film di dapur","gelap","drop_1","Aku","Ada Ibu di situ. Di kaca, di belakang kursi Mbah."],
		["t4","Kembalikan ke bangku kosong","diam","besi_0","Ratih kecil","Kalau aku pulang, orang yang duduk di sini nanti siapa?"]],
	8:[
		["b1","Berlindung di ceruk timur","diam","his_drag","Darmin","Dari sini kulihat orang melintas sampai ke seberang."],
		["j0","Periksa jejak di papan","biasa","step_kayu_1","Aku · dalam hati","Jejaknya mengarah ke sini, dari tengah jembatan yang putus."],
		["h2","Putuskan sambungan palsu","gelap","telepon_putus","Darmin","Sekarang dengar baik-baik. Siapa yang masih bicara?"]],
	9:[
		["loket","Jawab ketukan dari laci","gelap","ketuk","Ratih kecil","Bukain, Bu. Aku janji nggak batuk lagi."],
		["gerbong_n","Ambil syal Ratih","biasa","kertas","Lastri","Masih ada darahnya. Karsa, dia kedinginan."],
		["hall_s","Selimuti Ratih","gelap","breath_1","Karsa","Satu malam saja. Aku sudah bilang ke mereka, satu malam."]],
	10:[
		["s5","Ambil surat dari balik pintu","diam","kertas","Lastri","Pak Suroyo, surat pertama saya kembali lagi."],
		["m2","Sembunyikan di bawah meja","gelap","kopling","Lastri","Yang kedua sampai. Tapi yang membalas suara Bapak sendiri."],
		["e1","Bunyikan tanda penerimaan","biasa","peluit","Suroyo","Surat ketiga saya terima. Jangan kirim apa-apa lagi. Mereka ikut membaca."]],
	11:[
		["ujung","Nyalakan lentera terakhir","saklar","lentera","Darmin","Kalau dia datang, jangan lari. Menepi. Tunggu sampai lewat."],
		["b0","Tunggu di ceruk barat","diam","dia_napas","Darmin","Dia bawa tanganku. Tapi aku masih bisa merasakan hujan."],
		["r2","Lepaskan kabel dari rel","gelap","besi_1","Darmin","Terima kasih, Nak. Sudah bertahun-tahun aku ingin melepaskannya."]],
	12:[
		["peron_s","Matikan lampu halaman","saklar","padam","Suroyo","Selama lampu itu menyala, mereka masih menunggu perintah."],
		["hall_m","Dengarkan ruang tunggu","diam","ketuk","Mbah Karsa","Le. Sampai sekarang, kalau Ibumu batuk, aku masih bangun."],
		["loket","Buka jendela loket","biasa","gate_rattle","Aku","Mbah, dia sudah sembuh. Aku yang belum bisa pulang."]]}
