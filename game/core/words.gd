extends RefCounted
## Everything that is written or said in chapter one.
const PHONE := ["\"Halo? Waringin Tua?\"", "\"Kereta enam tiga masih menunggu di sinyal masuk.\"", "\"Ada yang titip pesan. Katanya kamu kenal ketukan ini.\"", "\"Beri tanda berangkat. Nanti semua bisa pulang. Kamu juga.\""]
const CAUGHT := ["Tangan di bahumu. Dingin.", "\"Peron ditutup, Nak.\"", "Dia sudah berdiri di belakangmu.", "\"Pulang, Nak. Belum waktunya.\""]
const FIRST := "Dia nggak nyakitin aku. Dia cuma nganterin aku balik ke tempat terang."
const FILM_IN := "Kamu ingat sampai di rumah dan membuka ransel.\nDi kameramu ada tujuh rekaman yang tak pernah kamu ambil."
const FILM_OUT := "Gerbangnya nggak pernah kebuka."
const FILM_LAST := "Kamu nggak pernah pulang.\nKamu naik ke kereta itu."
const WHY := {
	"Masuk ke stasiun": "Cari tahu KA 63 sebenarnya kenapa",
	"Intip ruang tunggu": "Dekati orang berseragam di antara bangku",
	"Nyalain listrik di ruang genset": "Orang itu cuma diam kalau ada cahaya",
	"Cek panel listrik": "Gensetnya nggak mau nyala",
	"Cari sekring di loket": "Tanpa sekring, gensetnya nggak bisa nyala",
	"Pasang sekring di ruang genset": "Lewat pintu belakang ruang tunggu",
	"Engkol gensetnya empat kali": "Biar lampu stasiunnya nyala",
	"Angkat telepon di kantor kepala stasiun": "Stasiun ini kosong dari 1974. Siapa yang nelepon?",
	"Baca buku dinas di meja": "Itu catatan kepala stasiun dari malam kejadian",
	"Ambil papan hijau di dinding, terus tarik tuas sinyal": "Tiga tanda berangkat: sinyal hijau, peluit, papan hijau",
	"Tarik tuas sinyal di pojok kantor": "Tanda pertama: sinyal hijau",
	"Ambil peluit di gerbong jalur 2": "Tanda kedua: peluit kondektur",
	"Balik ke peron, berdiri di tanda putih": "Tanda ketiga: angkat papan hijau di sana"}
const NOTES := {
	"catatan_1": ["Di meja loket", "14 September 1974\n\nSudah dua minggu KA 63 hilang. Pak Suroyo, kepala stasiun kami, ikut hilang. Tapi tiap malam saya masih lihat beliau berdiri di peron.\n\nKalau lampu nyala, beliau diam saja. Tadi sekring genset saya cabut sebentar. Begitu gelap, tahu-tahu beliau sudah di belakang saya.\n\nSekringnya saya tinggal di sini. Saya kapok jaga malam."],
	"catatan_2": ["Di meja genset", "CARA NYALAIN GENSET\n\n1. Pasang sekring di panel dekat pintu.\n2. Engkol empat kali.\n3. Tunggu sampai lampunya stabil.\n\nDi bawahnya, tulisan orang lain:\n\nKalau kena cahaya, dia diam. Kalau gelap, dia mendekat. Jangan berhenti di tempat gelap."],
	"catatan_3": ["Buku saku Karsa, kondektur KA 63", "Kereta baru boleh jalan kalau sudah ada tiga tanda:\nsinyal hijau, peluit, papan hijau.\n\nMalam ini Pak Suroyo tidak mau kasih tanda. Katanya yang nelepon itu bukan orang.\n\nSaya takut. Saya mau pulang saja. Peluitnya saya tinggal di gantungan."],
	"buku": ["Buku dinas Kepala Stasiun, 31 Agustus 1974", "23.41   KA 63 berhenti di sinyal masuk, menunggu tanda.\n23.44   Kondektur lari. Peluitnya masih di gerbong jalur 2.\n23.47   KA 63 seharusnya berangkat. Saya tahan.\n\nUrutan memberangkatkan:\n1. Tarik tuas tengah. Sinyal menjadi hijau.\n2. Tiup peluit kondektur.\n3. Angkat papan hijau dari tanda putih di peron.\n\n23.52   Saya tunggu.\n00.30   Saya tunggu.\n04.10   Saya masih menunggu."]}
