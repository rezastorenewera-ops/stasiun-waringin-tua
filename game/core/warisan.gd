extends RefCounted
## IDs 4 and 5 stay reserved for saves from the original two endings.
## Each investigation has a pair of independent sources and a destination.
## The operator needs both sources, but may visit them in either order.
const CAUGHT := ["Ada yang menarik karcismu dari belakang.", "Satu kursi belum terisi.", "Bunyi pelubang karcis. Lalu gelap."]
const FIRST := "Aku masih mendengar bunyi kertas itu sobek."
const NAMES := {6:"Karbon Biru",7:"Kamar Tiga",8:"Suara di Kawat",9:"Anak di Loket",10:"Kereta Pos",11:"Jaga Malam",12:"Atas Nama Siapa"}
const AREAS := {6:1,7:2,8:3,9:1,10:2,11:3,12:1}
const OPEN := {
	6:["KA 63 kembali. Semua pintunya masih terkunci.\nDi balik kaca ada anak kecil membawa kotak jahit merah.",
		"Di rumah, Ibu masih menyimpan kotak yang sama.\nDi tutupnya ada goresan namanya. Ratih.", "Nayla, cari tahu kenapa nama Ibu ada di kereta ini."],
	7:["Ibu selalu bilang, malam itu dia tidur di rumah.\nDi lutut Karsa ada anak enam tahun. Namanya tak masuk daftar.\nAnak itu Ibu. Dan kursinya masih menunggu pengganti."],
	8:["Di ujung rekaman terdengar dua suara Darmin.\nYang pertama kehabisan napas. Yang kedua tidak pernah menarik napas."],
	9:["31 Agustus 1974. Empat menit sebelum tengah malam.\nDi laci loket ada anak kecil yang takut batuk.", "Yang dijanjikan malam itu belum lahir.\nNamanya Nayla."],
	10:["Ada satu gerbong yang tak tercatat di jadwal.\nDi sinilah surat-surat yang tak pernah sampai disimpan."],
	11:["Jam di gardu sudah bergerak.\nTinggal satu salinan perjanjian yang belum ditemukan."],
	12:["04.06. Kereta kembali ke peron yang sama.\nDi seberang telepon, Ibu menunggu. Nayla, ini pilihanmu, bukan pilihan Mbah."]}
const EPILOG := {
	0:["Pagi itu, kamu membawa buku dinas ke kantor koran.","Di bawah tulisanmu muncul sebaris tinta basah.\n“Terima kasih sudah menggantikan saya malam ini.”\nSuroyo"],
	1:["Koran pagi itu memuat nama Karsa.\nUntuk pertama kalinya, di sebelah nama Suroyo tertulis “tidak bersalah”.","Ibu melepas foto Mbah dari dinding.\nMalamnya, dari gardu kosong, terdengar dua ketukan cepat. Satu pelan.","Ibu mengangkat tangan, lalu menurunkannya lagi.\nKali ini pintu itu tidak dibuka."],
	2:["Kamera itu sampai di rumah. Kamu tidak.\nDi halaman terakhir buku dinas, tulisanmu terus berulang.","“04.12. Semua penumpang sudah turun. Saya masih menunggu.”","Setiap malam Ibu datang membawa dua bungkus nasi.\nPaginya, satu sudah kosong."],
	3:["Tiga saksi. Tiga salinan. Tak satu pun memuat persetujuanmu.\nUntuk pertama kalinya, nomor 63 dibiarkan kosong.","Ibu menyerahkan rekaman itu ke redaksi sendiri.\nDi rumah, Nayla dan Ibu memasang kembali foto Mbah.","Dua ketukan cepat. Satu pelan.\nKali ini dari dalam rumah. Ibu sedang mengajari anak tetangga menjahit."]}
const ENDINGS := ["Dinas Selesai","Nama di Koran","Penjaga Baru","Pintu Rumah"]
const DECISIONS := {
	7:["Simpan pita sebagai bukti", "Putar sampai habis untuk Ibu"],
	9:["Simpan cetakan jempol Ratih", "Kembalikan ke kotak jahit"],
	11:["Bawa lembar asli Darmin", "Kuburkan di bawah lentera"],
	12:["Karsa harus bertanggung jawab", "Nayla yang akan berjaga", "Batalkan perjanjian dengan tiga bukti"]}
const EVIDENCE := {7:"Pita Ratih",9:"Cap jempol anak",11:"Lembar Darmin"}
# destination, case, alarm, sources, instrument, result
# Instruments: lock, chronological chain, relay board, winding circuit, deduction, choice.
const FILES := {
6:[
["loket","Laci barang hilang",0,[["hall_s","Daftar titipan","KA 63    /    Jalur 2\n\nKolom di buku titipan sudah luntur. Yang tersisa hanya kepala tabel.\n\nJALUR    ·    NOMOR KARCIS"],["kantor_m","Robekan kuitansi","KARCIS ANAK    No. 017\n\nNama penumpang dicoret. Ada bekas benang merah menempel di kertas karbon."]],["kode","Laci barang hilang","2017"],"Sehelai karbon biru menempel pada kain. Ada nama Ibu."],
["gudang_s","Listrik cadangan",1,[["lorong","Trafo","Lima bekas hangus membentuk tanda tambah. Kaca di keempat sudut masih jernih."],["peron_m","Tanda di tiang","Waktu listrik putus, Ratih digendong keluar kereta. Di foto, lengan yang menggendongnya memakai seragam abu-abu."]],["relai","Listrik cadangan",3,71],"Lampu menyala. Di kaca ada bekas telapak anak dari dalam."],
["kantor_p","Urutan dinas",0,[["gudang_e","Jurnal teknisi","23.35 kabel putus. 23.41 kereta tiba. Enam menit kemudian peluit dari peron. Saya tidak melihat siapa yang meniupnya."],["tanda","Kuitansi basah","23.44 tas anak masuk loket. 23.50 kunci diserahkan kepada petugas malam."]],["urut","Urutan dinas",["Kabel putus","Kereta tiba","Tas dititipkan","Peluit berbunyi","Kunci diserahkan"]],"Tas masuk tiga menit sebelum peluit. Mbah punya waktu untuk kembali."],
["hall_u","Kantong pos",1,[["loket_m","Formulir biru","Petugas loket bernama Lastri. Di kolom penerima tertulis satu huruf L. Tanda tangan Karsa ada di kolom penyerah."],["peron_u","Buku saku","Suroyo di peron, Darmin di gardu. Hanya petugas loket yang punya kunci laci."]],["saksi","Siapa yang menerima titipan Karsa?",["Darmin","Lastri","Suroyo"],1],"Lastri menyimpan karcis anak itu di dalam bungkus benang."],
["gerbong_m","Jalur pengantar",1,[["tangga","Label pengiriman","Kamar tiga. Atas nama Ratih. Isi satu kaset tanpa kotak."],["rel_n","Sepotong peta","Kabel dari loket masuk ke kereta melalui tangga. Di foto peresmian, tiap terminal menyala."]],["jalur","Jalur pengantar",4,63],"Suara Ibu waktu kecil terdengar dari pengeras suara. “Pak, tanganmu berdarah.”"]],
7:[
["m2","Pintu restorasi",0,[["t3","Tiket makan","Ada enam cap bulat dan dua cap tambahan untuk anak yang makan gratis."],["t5","Nota dapur","Bon restorasi    /    Kamar 03\n\nAda dua kolom di tutup kotak bekal. Jumlah cap dan nomor kamar."]],["kode","Pintu restorasi","803"],"Di balik tutup bekal ada tanggal lahir Ibu. Dia benar-benar ikut."],
["k3","Perekam saku",2,[["d1","Bungkusan gula","Baterai perekam dibungkus kertas gula agar tidak beradu saat orang berjalan."],["k1m","Meja kondektur","Tutup belakang perekam dicongkel dengan mata pelubang karcis. Lampu rekamnya masih hidup."]],["jalur","Perekam saku",4,147],"Ratih berbisik, “Kalau aku turun, kursiku buat siapa?”"],
["e1","Pemeriksaan saksi",2,[["s5","Cerita penumpang","Anak itu melewati restorasi sebelum kami mendengar rem. Saya menjatuhkan cangkir tepat sesudah rem."],["k2","Kaset sisi A","Sesudah suara pecahan, Lastri memanggil Ratih. Tepat sebelum anak itu lewat terdengar kunci diputar."]],["urut","Pemeriksaan saksi",["Kunci","Langkah anak","Rem","Cangkir pecah","Lastri memanggil"]],"Saat kunci berputar, suara ketukan Mbah sudah ada di dalam kamar."],
["d2","Sekring perekam",2,[["k4","Dinding kamar","Empat baut tutup perekam tertinggal di atas bantal. Semuanya berkarat kecuali satu."],["m0","Jadwal siaran","Saluran empat tidak menyiarkan apa pun setelah tengah malam. Namun jarumnya masih bergerak."]],["relai","Sekring perekam",4,177],"Dua orang memanggil Ibu dengan panggilan yang sama. Salah satunya tak pernah menarik napas."],
["k3","Suara Ratih",0,[["t1","Peringatan teknisi","Kepala penghapus macet. Tiap satu putaran penuh, suara di pita hilang."],["m9","Catatan Ratih dewasa","Aku ingin sekali mendengar Bapak memanggilku sekali lagi. Kalau kau memilih memutarnya, jangan sisakan bagian terakhir."]],["pilih","Pita Ratih"],"Ada suara lain di bawah suara Mbah. Darmin menyebut sebuah nomor sambungan."]],
8:[
["h2","Nomor gardu",0,[["r2","Tiang kawat","Catatan teknisi\n\nNomor sambungan lama sama dengan jam dan menit panggilan pertama."],["j0","Jam pengawas","Jarum jam berhenti di 23.35. Saat itu Darmin sempat berteriak dua kata sebelum sambungan mati."]],["kode","Nomor gardu","2335"],"“Saya dengar anak itu menangis. Saya masih di sini.”"],
["b1","Kotak lintas",2,[["h0","Sepatu kiri","Air mengalir keluar sepatu meski dibalik. Di solnya ada potongan tembaga."],["j1","Isolator","Kabel timur terputus rapi. Bekas gigi tangnya sama dengan tang karcis di kereta."]],["jalur","Kotak lintas",5,304],"Kabel putus karena dipotong. Seseorang mencoba menghentikan suara palsu."],
["ujung","Dua Darmin",2,[["b0","Pita gardu","Panggilan pertama diselingi batuk dan bunyi air. Di panggilan kedua, kalimat yang sama terulang tanpa jeda."],["c1","Balok patah","Di ujung kalimat pertama, Darmin menjatuhkan lentera. Di kalimat kedua tak ada bunyi lentera."]],["saksi","Suara mana yang berasal dari atas jembatan?",["Yang mengulang kata","Yang mengaku aman","Yang diselingi batuk"],2],"Darmin memotong kawat dengan tang yang dipinjamnya dari Karsa."],
["wesel","Baterai sinyal",2,[["j2","Lentera tua","Ada secarik kertas dalam minyak. “Hanya kawatnya yang bisa saya putus. Janji Bapak itu urusan lain.”"],["r3","Peti porselen","Kerusakan pada rangkaian ini memadamkan lampu di gardu. Cahaya di ujung jembatan ternyata berasal dari tempat lain."]],["relai","Baterai sinyal",4,246],"Di tanah muncul jejak kaki kecil menuju gardu."],
["h2","Saluran pulang",0,[["r0","Buku perjalanan","Darmin melihat KA 63 setelah jembatan putus. Karsa turun sesudah kereta berhenti."],["r4","Gagang retak","Sesudah Karsa turun, Ratih dibawa ke loket. Baru setelah mendengar tiruan suaranya, Darmin memotong kabel. Tiruan itu datang setelah Ratih aman."]],["urut","Saluran pulang",["Jembatan putus","KA 63 berhenti","Karsa turun","Ratih di loket","Suara palsu","Kawat dipotong"]],"“Lastri melihat siapa yang memegang tangan anak itu.”"]],
9:[
["kantor_m","Arsip pegawai",0,[["hall_t","Stempel pegawai","Lastri mendapat nomor 41. Suroyo mendapat 26. Karsa tidak terdaftar sebagai petugas stasiun."],["gudang_p","Buku gaji","Paraf penerima titipan dan kepala stasiun, berurutan. Di bawahnya, empat kotak bekas stempel."]],["kode","Arsip pegawai","4126"],"Di arsip, nama Lastri sudah dihapus. Lekukan hurufnya masih terasa."],
["loket","Laci jahit",1,[["peron_k","Jarum patah","Ratih menusuk jarinya waktu bersembunyi. Ada bekas darah di benang putih."],["hall_m","Kain putih","Sebuah jahitan membentuk jalur yang sama dengan diagram pada kunci listrik loket."]],["jalur","Laci jahit",5,479],"Di bawah laci ada formulir penyerahan satu giliran jaga."],
["gudang_s","Cap jempol",1,[["lorong_k","Kaca pembesar","Sidik jari pada lembar pertama lebarnya enam milimeter. Di kanan ada luka tusuk jarum."],["kantor_b","Catatan Lastri","Jempol Karsa delapan belas milimeter. Tangan Suroyo tak pernah menyentuh kertas. Ratih menangis saat jarinya ditekan."]],["saksi","Cap siapa yang dipakai sebagai persetujuan?",["Ratih","Karsa","Lastri"],0],"Karsa menuntun jari Ibu. Dia belum bisa menulis namanya sendiri."],
["peron_m","Pengeras suara",1,[["loket_m","Boks saklar","Waktu listrik mati, Lastri berteriak memanggil kepala stasiun. Tak ada yang datang."],["gudang_e","Sekring porselen","Di balik sekring, sebuah kalimat ditulis dengan kuku. “Yang pertama lahir setelah anak ini.”"]],["relai","Pengeras suara",4,392],"Nama yang dijanjikan Mbah belum ada malam itu. Nama itu milikku."],
["kantor_p","Kotak benang",0,[["tanda","Surat Ibu","Kalau kau menemukan kotak merah itu, taruh kembali semua isinya. Aku ingin mengingat Bapak sebagai orang yang menggendongku."],["hall_n","Salinan Lastri","Cap ini satu-satunya bukti bahwa anak itu belum cukup umur untuk menyetujui perjanjian."]],["pilih","Kotak jahit"],"Lastri mengirim salinan lain lewat kereta pos. Alamatnya rumah kita."]],
10:[
["d1","Karung surat",2,[["k3","Nomor kiriman","Kiriman Lastri diberangkatkan pada tanggal 31. Bulannya Agustus. Tidak pernah sampai ke alamat tujuan."],["s0","Buku pos","Cap kantor pos\n\nBULAN    /    TANGGAL\n    _ _                _ _"]],["kode","Karung surat","0831"],"Tujuh surat, semuanya dibuka dan direkatkan kembali."],
["t5","Rute surat",2,[["m1","Stempel ungu","Surat dari loket melewati dapur lalu dipindahkan ke kamar kondektur sebelum sampai di lokomotif."],["t2","Catatan penyortir","Setelah lokomotif, tas diserahkan ke petugas jembatan. Dari sana langsung ke rumah tujuan."]],["urut","Rute surat",["Loket","Dapur","Kamar kondektur","Lokomotif","Gardu","Rumah"]],"Ada bekas lem di meja kondektur. Mbah sendiri yang membuka suratnya."],
["k4","Mesin salin",2,[["m9","Catatan tukang pos","Seorang laki-laki membeli amplop kosong yang sama setiap tahun. Selalu tanggal 31 Agustus."],["k2","Kertas karbon","Pada lembar paling bawah ada satu kalimat yang dicoba berulang-ulang. “Ratih, Bapak tidak tahu cara membetulkannya.”"]],["jalur","Mesin salin",5,597],"Dalam tiap amplop kosong ada upah satu malam. Uangnya tak pernah diambil."],
["e2","Satu giliran",2,[["k1","Daftar jaga","Giliran yang diberikan tanpa persetujuan hanya sah jika tak ada saksi yang berani menentang."],["s4","Nota pembayaran","Penjaga menerima nama, bukan uang. Penyerah boleh menggantikan pewaris jika namanya diumumkan di depan umum."]],["saksi","Apa yang bisa memindahkan utang kembali kepada Karsa?",["Uang lima puluh tahun","Nama Karsa diumumkan","Membuang karcis"],1],"Mbah bisa menggantikanku. Syaratnya, semua orang tahu perbuatannya."],
["t1","Siaran terakhir",2,[["d2","Mikrofon","Kabel disembunyikan di bawah timbangan dapur. Ada sobekan surat dari Darmin."],["t4","Sampul kosong","“Saya saksi kedua. Bekas minyak lentera di kertas itu dari tangan saya.”"]],["relai","Siaran terakhir",5,510],"“Kau anak Ratih? Saya menunggu sejak dia masih sekecil itu.”"]],
11:[
["b0","Besi penanda",2,[["j0","Peta tiang","Letak ceruk dalam meter penuh\n\nTIMUR    /    BARAT\n    _ _              _ _"],["b1","Daftar inspeksi","Ceruk timur 40 meter. Ceruk barat 49,8 meter. Ujung patahan 56 meter."]],["kode","Besi penanda","4049"],"Darmin menyimpan kunci di sini agar peniru suaranya tak bisa mengambilnya."],
["h2","Buku panggilan",2,[["ujung","Kabel bumi","Serabut terakhir masih tertanam di bantalan. Ada warna biru di bawah kuku orang yang mencabutnya."],["r4","Potongan mikrofon","Warna yang sama dengan karbon di kuitansi. Darmin menyalin pembicaraan sebelum memutus kawat."]],["jalur","Buku panggilan",5,801],"“Atas nama siapa?” Suara Mbah menjawab begitu pelan hingga hampir hilang."],
["j1","Kata terakhir",2,[["wesel","Transkrip Lastri","Karsa menjawab sebelum penyerahan. Ratih batuk sesudah jarinya dicap. Lastri menarik kertas sesudah batuk."],["r1","Rekaman cadangan","Pertanyaan mendahului jawaban. Sesudah Lastri menarik kertas, Darmin memutus kawat."]],["urut","Kata terakhir",["Pertanyaan","Karsa menjawab","Cap jempol","Ratih batuk","Kertas ditarik","Kawat putus"]],"“Anak pertamanya. Asal yang ini boleh pulang.”"],
["ujung","Lampu penjaga",2,[["c1","Kartu perawatan","Terakhir kali semua lampu pemeriksaan menyala, suara di sambungan itu berhenti."],["j3","Kunci kecil","Lilin di dalam lentera padam sejak lama. Yang masih menyala adalah nama penjaganya."]],["relai","Lampu penjaga",5,919],"“Setiap kali orang membaca lembar itu, saya mendengar sungai lagi.”"],
["r2","Permintaan Darmin",0,[["b1","Lembar asli","Di bawah kata “setuju” tak ada tanda tangan. Hanya cap jari kecil. Aku masih ingat suara Ratih di rekaman itu."],["h0","Kain kafan","Jika lembar itu dikubur, Darmin tak perlu lagi mendengar detik-detik terakhirnya. Tak akan ada salinan lain."]],["pilih","Lembar terakhir"],"Peluit terdengar dari rumah. Sudah waktunya menelepon Ibu."]],
12:[
["kantor_m","Nomor rumah",0,[["loket","Buku alamat","Ratih, umur 06 tahun.\n\nDi bawahnya ada tulisan tangan Mbah. “Umur anak, kursi Bapak.”"],["peron_s","Amplop Ibu","Di dalam amplop ada secarik kain dari sandaran kursi kondektur. Masih terbaca angka 63."]],["kode","Nomor rumah","0663"],"“Nak? Sudah lama Ibu menunggu kamu menelepon.”"],
["gudang_m","Penguat peron",1,[["hall_u","Pengumuman","Kepala stasiun bisa menahan kereta. Hanya orang yang mewarisi nama bisa membatalkan giliran jaga."],["lorong_l","Catatan pengganti","Suroyo sudah bekerja lebih dari lima puluh tahun tanpa satu malam pun pulang."]],["jalur","Penguat peron",5,963],"Pak Suroyo melepas topinya. Rambutnya putih semua."],
["gerbong_k","Tanda tangan",1,[["tangga","Surat pernyataan","Jika pewaris membubuhkan nama sendiri, keluarganya dapat pulang tanpa pernah tahu alasan dia tertinggal."],["rel_a","Jadwal gerbong","Satu giliran berarti setiap malam sampai pengganti berikutnya ditemukan."]],["saksi","Apa akibatnya jika kau menulis namamu?",["Hanya semalam di sini","Karsa menggantikanmu","Berjaga tanpa batas"],2],"Ibu tahu. Bertahun-tahun, dia menyimpan satu kunci rumah di bawah pot."],
["hall_s","Papan nama",1,[["gerbong_a","Daftar turun","Enam puluh dua nama sudah dicentang. Tinggal ruang kosong di bawah garis terakhir."],["hall_n","Papan pengawas","Mesin tak bisa memilih nama. Suara di seberang tak boleh memilih untukmu."]],["relai","Papan nama",5,1023],"Pintu kereta membuka satu per satu. Seseorang meletakkan topi merah di meja."],
["kantor_p","Nama terakhir",0,[["loket_m","Ratih","“Bapak menyelamatkan Ibu. Tapi kamu juga anak seseorang. Ibu tak akan memintamu menggantikan siapa pun.”"],["tanda","Suroyo","“Saya pernah menulis nama anak saya di sini. Lalu saya coret. Sudah lima puluh tahun dia mengira saya mati.”"]],["pilih","Atas nama siapa?"],"Pena menyentuh kertas. Untuk pertama kalinya, jam bergerak melewati 04.11."]]}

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

# A reel plays out in the world halfway through each investigation.
# location, interaction, condition, sound, voice, words
const REELS := {
	6:[
		["peron_u","Padamkan lampu peron","saklar","saklar","Lastri","Pak, anakmu masih di ruang tunggu."],
		["hall_m","Cari anak di bawah bangku","gelap","ketuk","Ratih kecil","Bapak bilang kalau aku diam, keretanya pergi."],
		["gudang","Hidupkan genset","saklar","genset_hidup","Lastri","Itu bukan suara bapakmu. Dia masih di loket, Nak."]],
	7:[
		["k3","Ambil kaleng film","biasa","ambil","Karsa","Pegang yang erat. Jangan sampai tutupnya lepas."],
		["d1","Cuci film di dapur","gelap","drop_1","Nayla","Ada Ibu di situ. Di kaca, di belakang kursi Mbah."],
		["t4","Kembalikan ke bangku kosong","diam","besi_0","Ratih kecil","Kalau aku pulang, orang yang duduk di sini nanti siapa?"]],
	8:[
		["b1","Berlindung di ceruk timur","diam","his_drag","Darmin","Dari sini kulihat orang melintas sampai ke seberang."],
		["j0","Periksa jejak di papan","biasa","step_kayu_1","","Jejaknya mengarah ke sini, dari tengah jembatan yang putus."],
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
		["hall_m","Dengarkan ruang tunggu","diam","ketuk","Mbah Karsa","Nduk. Sampai sekarang, kalau Ibumu batuk, aku masih bangun."],
		["loket","Buka jendela loket","biasa","gate_rattle","Nayla","Mbah, dia sudah sembuh. Aku yang belum bisa pulang."]]}

# A private correspondence. None of these letters is required for the verdict.
const LETTERS := {
	6:["hall_t","Pola baju, 1974","Lastri,\n\nKalau Ratih tidur, tolong ukur lengannya pakai benang merah ini. Lebihkan dua jari. Lebaran kemarin bajunya sudah sesak sebelum sempat dipakai.\n\nKarsa"],
	7:["l2","Di balik bon makan","Pak,\n\nRatih tidak mau diukur. Katanya kalau Bapak pulang, Bapak sendiri yang harus mengukur. Benangnya dia ikatkan ke kelingking saya.\n\nLastri"],
	8:["h1","Kertas pembungkus obat","Lastri,\n\nTadi malam Karsa datang ke gardu membawa baju anaknya. Di telepon ada suara minta dibukakan pintu. Karsa menunggu sampai suara itu batuk.\n\nBaru setelah itu dia menangis.\nDarmin"],
	9:["gerbong_b","Surat dengan huruf besar","BU LASTRI\n\nBAJU RATIH SUDAH JADI. SAKUNYA DUA. SATU BUAT KELERENG. SATU BUAT TANGAN BAPAK.\n\nDi bawahnya ada jiplakan tangan kecil. Jari kelingkingnya dilingkari tinta merah."],
	10:["k4m","Amplop tanpa perangko","Lastri,\n\nAku menemukan baju itu lagi. Di saku kiri ada kelereng. Di saku kanan ada karcis atas nama Nayla. Dia bahkan belum lahir waktu baju itu dijahit.\n\nRatih"],
	11:["c0","Surat yang dicoret","Nduk,\n\nBapak sudah mencoba menggunting karcis itu. Pagi ini dua potongannya sudah tersambung lagi. Jahitannya kecil-kecil, persis jahitanmu.\n\nKalau nanti anakmu bertanya, jangan bilang Bapak orang baik.\n\nKarsa"],
	12:["gudang_u","Saku sebelah kanan","Nayla,\n\nWaktu kamu kecil, kalau takut kamu selalu menggenggam kelingking Ibu. Malam ini Ibu melepas jahitan di saku kanan itu, satu per satu.\n\nKalau tanganmu terasa hangat, itu tangan Ibu.\n\nRatih"]}
const POSTSCRIPT := {
	1:"Di antara surat pembaca, Ibu menemukan pola baju itu.\nDi bawahnya tertulis nama Lastri, dengan tulisan tanganmu.",
	2:"Ibu menjahit saku kecil di seragam jagamu.\nSetiap subuh, ada satu kelereng baru di dalamnya.",
	3:"Di rumah, Ibu mengukur lenganmu dengan benang merah.\nSeperti dulu, dilebihkan dua jari."}
