extends RefCounted
## Everything that is written or said in chapter two.
const PHONE := ["\"Le? Ini Mbah.\"", "\"Mbah capek jaga kursi itu sendirian.\"", "\"Duduk saja, Le. Sebentar lagi sampai.\""]
const CAUGHT := ["Tangan di bahumu. Basah.", "\"Duduk saja, Le.\"", "Dia sudah berdiri di belakangmu.", "\"Enam puluh tiga.\""]
const FIRST := "Dia datang ke cahaya. Matiin senter, terus diam."
const WHY := {
	"Baca kertas di saku": "Aku nggak pernah nyimpan kertas ini",
	"Pergi ke lokomotif, tarik remnya": "Jembatan di depan udah putus",
	"Cari karcismu di kursi 63": "Pintu depan cuma kebuka kalau karcisnya udah dilubangin",
	"Lubangin karcisnya di papan kondektur": "Alatnya di dekat daftar penumpang",
	"Buka pintu depan": "Cepat, sebelum dia sampai ke sini",
	"Cari jalan ke gerbong depan": "Dia datang ke cahaya. Lampunya bisa buat mancing dia",
	"Pancing dia biar pergi dari pintu": "Matiin lampu depan, nyalain lampu dapur",
	"Cari jalan ke lokomotif": "Keretanya harus berhenti sebelum jembatan",
	"Ambil engkol rem di dinding": "Tanpa engkol, remnya nggak bisa diputar",
	"Pergi ke lokomotif": "Keretanya harus berhenti sebelum jembatan",
	"Kurung dia di kamar kosong, pancing pakai lampu": "Nyalain lampu kamarnya, tunggu dia masuk, terus kunci pintunya",
	"Masuk ke lokomotif": "Remnya ada di kabin masinis",
	"Pasang engkol di rem tangan": "Jembatannya udah dekat",
	"Putar remnya tiga kali": "Jembatannya udah dekat"}
const NOTES := {
	"surat": ["Kertas di saku", "Nak, yang di kereta ini bukan saya. Itu yang tadi meneleponmu. Dia mau kereta ini jatuh dari jembatan, lengkap 63 orang. Bertahun-tahun saya tahan.\n\nJembatannya sudah putus. Tarik rem di lokomotif sebelum kalian sampai ke sana.\n\nSaya diam kalau kena cahaya. Dia kebalikannya: dia datang ke cahaya. Kalau dia dekat, matikan sentermu, jangan bergerak.\n\nSuroyo, kepala stasiun"],
	"daftar": ["Daftar penumpang KA 63", "Ada 62 nama. Semuanya sudah dicentang.\n\n63. Karsa, kondektur\n\nNama itu dicoret. Di bawahnya, tintanya masih basah:\n\ndiganti cucunya\n\n\nPintu depan cuma dibuka buat karcis yang sudah dilubangi."],
	"catatan_1": ["Di meja bar", "Saklar lampu depan dan lampu dapur ada di tiang ini.\n\nDia selalu ke lampu yang paling baru nyala. Nyalakan yang jauh, matikan yang dekat, terus lewat.\n\nJangan dua-duanya mati. Kalau gelap semua, kita tidak tahu dia di mana."],
	"catatan_2": ["Surat Karsa yang tidak pernah dikirim", "Saya bilang ke semua orang, waktu keretanya hilang saya lagi turun. Itu bohong. Saya kabur.\n\nDari gagang telepon itu terdengar ketukan saya. Dua cepat, satu pelan. Padahal peluit masih saya genggam. Saya belum mengetuk apa-apa.\n\nKoran bilang Pak Suroyo yang memberangkatkan kereta itu. Padahal beliau yang menahannya. Saya tahu, dan saya diam saja.\n\nEnam puluh dua orang. Maafkan saya.\n\nKarsa"],
	"catatan_3": ["Laporan masinis", "23.41   Berhenti di sinyal masuk Waringin Tua.\n23.47   Dapat tanda berangkat.\n23.47   Rem tidak bisa diputar. Engkolnya hilang.\n23.47   Jembatan.\n23.47   Jembatan.\n23.47   Jembatan."]}
