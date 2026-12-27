extends RefCounted
## What the player has to know to follow the story: told in plain words before each chapter, kept in "Catatan" in the pause menu, and rounded off at the end.
const BEFORE := {
	1: ["31 Agustus 1974.\nKereta malam KA 63 hilang di dekat Stasiun Waringin Tua,\nbareng 62 penumpangnya.",
		"Semua orang nyalahin kepala stasiunnya, Pak Suroyo.\nKatanya dia yang nyuruh kereta itu jalan.",
		"Yang selamat cuma satu orang: kondekturnya, Karsa.\nDia kakekmu.",
		"Mbah Karsa nggak pernah mau cerita kenapa dia bisa selamat.\nMinggu lalu dia meninggal.",
		"Di buku saku Mbah, kamu nemu karcis lama KA 63.\nMalam ini kamu datang ke Waringin Tua.\nKamu mau tahu apa yang sebenarnya terjadi."],
	2: ["Suara di telepon nyuruh kamu memberangkatkan KA 63.\nKamu nurut.\n\nSekarang kamu ada di dalam keretanya."],
	3: ["KA 63 berhenti pas sebelum jembatan yang putus.\nKe-62 penumpangnya masih di dalam.", "Yang nelepon itu juga.\nDan pintunya barusan kebuka."],
	4: ["KA 63 nggak jadi lewat jembatan.\nKeretanya akhirnya pulang ke Waringin Tua."]}
const AFTER := ["Lima puluh tahun lebih, semua orang ngira\nPak Suroyo yang bikin KA 63 celaka.",
	"Padahal justru dia yang nahan kereta itu tiap malam,\nbiar penumpangnya nggak jatuh ke kali.",
	"Mbah Karsa tahu itu. Tapi dia nggak pernah berani bilang.",
	"Di balik karcis Mbah, kamu tulis satu kalimat.\n“Pak Suroyo menahan KA 63.”\nBesok, kamu akan bawa karcis itu ke kantor koran."]
# ---- "Catatan": what he knows. [what must have happened, what he writes down]
const START := ["KA 63 hilang 31 Agustus 1974, bareng 62 penumpang. Yang disalahin kepala stasiunnya, Pak Suroyo.", "Kondekturnya Mbah Karsa, kakekku. Cuma dia yang selamat, dan dia nggak pernah mau cerita."]
const DONE := {
	1: "Ada suara di telepon stasiun yang nyuruh aku ngasih tanda berangkat. Aku nurut, dan sekarang aku ada di dalam KA 63.",
	2: "Keretanya berhasil kuhentikan sebelum jembatan yang putus. Ternyata malam itu Mbah kabur, terus diam aja waktu Pak Suroyo disalahin.",
	3: "Relnya udah kubelokin, jadi KA 63 pulang. Pak Suroyo datang dan nahan si Penelepon."}
const FACTS := {
	1: [["hilang", "Ada yang meniru ketukan Mbah. Di ruang tunggu kulihat orang berseragam. Kalau kena cahaya dia diam. Kalau gelap dia mendekat."], ["telepon", "Ada yang nelepon, minta KA 63 diberangkatkan. Katanya semua bisa pulang, aku juga."], ["buku", "Kereta butuh tiga tanda: sinyal hijau, peluit, papan hijau. Pak Suroyo nggak pernah ngasih."], ["kirim", "KA 63 udah kuberangkatkan. Gerbangnya kebuka."]],
	2: [["surat", "Yang nelepon itu bukan manusia. Dia mau KA 63 jatuh dari jembatan. Selama ini Pak Suroyo yang nahan keretanya."], ["surat", "Si Penelepon datang ke cahaya. Kalau dia dekat: matiin senter, jangan gerak."], ["daftar", "Kursi 63 dulu kursi Mbah. Sekarang jadi kursiku."], ["karsa", "Malam itu Mbah kabur, terus diam aja waktu Pak Suroyo disalahin."], ["terkunci", "Si Penelepon udah kukunci di kamar kelas satu."]],
	3: [["sorot", "Pak Suroyo nunjukin jalan. Selama ada lampu yang lebih terang, si Penelepon nggak ngejar aku."], ["log", "Si Penelepon niru suara penjaga jembatan, biar keretanya tetap jalan."], ["log", "Kalau tuas weselnya dibelokin, kereta balik ke Waringin Tua dan nggak lewat jembatan."], ["kunci", "Kunci weselnya udah kuambil."], ["belok", "Relnya udah belok. Tinggal ngasih tanda berangkat."]],
	4: [["buku", "Buku dinas Pak Suroyo berhenti di jam 04.10. Baris terakhirnya belum ditulis."], ["tulis", "Baris terakhirnya udah kutulis. Tugas Pak Suroyo selesai."]]}
static func known(part: int, f: Dictionary) -> Array[String]:
	var o: Array[String] = []; o.assign(START); var now := 3 if part == 5 else part
	for n in range(1, now): o.append(DONE[n])
	for q in FACTS.get(now, []): if bool(f.get(q[0], false)): o.append(q[1])
	return o
