extends RefCounted
## What the player has to know to follow the story: told in plain words before each chapter, kept in "Catatan" in the pause menu, and rounded off at the end.
const BEFORE := {
	1: ["31 Agustus 1974. KA 63 hilang bersama 62 penumpang.\nOrang sekampung menyalahkan Pak Suroyo, kepala stasiun.",
		"Satu orang selamat. Karsa, kondektur kereta itu.\nMbahmu. Sampai meninggal minggu lalu, dia tutup mulut.\nNamamu Nayla. Ibu melarangmu ke stasiun ini.",
		"Di saku seragamnya kamu menemukan karcis KA 63.\nDi belakangnya ada tulisan tangan Mbah.\n“Kalau dengar suaraku di sana, jangan jawab.”\nKamu datang juga. Kamu ingin tahu kenapa Mbah lari."],
	2: ["Di rekaman terakhir, kamu naik KA 63.\nSekarang terdengar bunyi roda di bawah kakimu.\nKereta ini menuju jembatan yang sudah putus.\nNayla, cari remnya sebelum sampai."],
	3: ["KA 63 berhenti di tepi Kali Lawang. Jembatannya putus.\nDari gerbong belakang terdengar pintu dibuka.\nKalau weselnya dibelokkan, kereta bisa pulang.\nKalau tidak, dia menunggu di kursi 63."],
	4: ["Menjelang subuh, untuk pertama kalinya sejak 1974,\nKA 63 masuk Stasiun Waringin Tua."]}
const AFTER := ["Pagi itu, kamu bawa buku dinas Pak Suroyo ke kantor koran.",
	"Di halaman terakhir, tepat di bawah tulisanmu,\nada sebaris tinta yang masih basah.",
	"“Terima kasih sudah menggantikan saya malam ini.”\n\nSuroyo"]
# ---- "Catatan": what he knows. [what must have happened, what he writes down]
const START := ["KA 63 hilang 31 Agustus 1974, bareng 62 penumpang. Yang disalahin kepala stasiunnya, Pak Suroyo.", "Cuma Mbah Karsa, kondekturnya, yang selamat. Aku, Nayla, cucunya. Di balik karcisnya tertulis “Kalau dengar suaraku di sana, jangan jawab.” Ibu melarangku datang. Aku datang juga."]
const DONE := {
	1: "Ada suara di telepon stasiun yang nyuruh aku ngasih tanda berangkat. Aku nurut, dan sekarang aku ada di dalam KA 63.",
	2: "Keretanya berhasil kuhentikan sebelum jembatan yang putus. Ternyata malam itu Mbah kabur, terus diam aja waktu Pak Suroyo disalahin.",
	3: "Relnya udah kubelokin, jadi KA 63 pulang. Pak Suroyo datang dan nahan si Penelepon."}
const FACTS := {
	1: [["hilang", "Ada yang meniru ketukan Mbah. Di ruang tunggu kulihat orang berseragam. Kalau kena cahaya dia diam. Kalau gelap dia mendekat."], ["telepon", "Ada yang nelepon, minta KA 63 diberangkatkan. Katanya semua bisa pulang, aku juga."], ["buku", "Kereta butuh tiga tanda: sinyal hijau, peluit, papan hijau. Pak Suroyo nggak pernah ngasih."], ["kirim", "KA 63 udah kuberangkatkan. Gerbangnya kebuka."]],
	2: [["surat", "Yang nelepon itu bukan manusia. Dia mau KA 63 jatuh dari jembatan. Selama ini Pak Suroyo yang nahan keretanya."], ["surat", "Dia lewat begitu dekat sampai tercium bau lumpur. Waktu itu senterku mati. Aku bahkan nggak berani bernapas."], ["daftar", "Kursi 63 dulu kursi Mbah. Sekarang jadi kursiku."], ["karsa", "Malam itu Mbah kabur, terus diam aja waktu Pak Suroyo disalahin."], ["terkunci", "Si Penelepon udah kukunci di kamar kelas satu."]],
	3: [["sorot", "Pak Suroyo nunjukin jalan. Selama ada lampu yang lebih terang, si Penelepon nggak ngejar aku."], ["log", "Si Penelepon niru suara penjaga jembatan, biar keretanya tetap jalan."], ["log", "Kalau tuas weselnya dibelokin, kereta balik ke Waringin Tua dan nggak lewat jembatan."], ["kunci", "Kunci weselnya udah kuambil."], ["belok", "Relnya udah belok. Dari sini kelihatan lampu Waringin Tua."]],
	4: [["buku", "Buku dinas Pak Suroyo berhenti di jam 04.10. Baris terakhirnya belum ditulis."], ["tulis", "Baris terakhirnya udah kutulis. Tugas Pak Suroyo selesai."]]}
static func known(part: int, f: Dictionary) -> Array[String]:
	var o: Array[String] = []; o.assign(START); var now := 3 if part == 5 else part
	for n in range(1, now): o.append(DONE[n])
	for q in FACTS.get(now, []): if bool(f.get(q[0], false)): o.append(q[1])
	return o
