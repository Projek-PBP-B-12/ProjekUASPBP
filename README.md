<p align="center">
  <img src="docs/screenshots/titiklapar_logo.png" alt="Logo TitikLapar" width="112" />
</p>

# TitikLapar Mobile - Projek UAS PBP B Kelompok 12

## Nama dan NPM Anggota Kelompok

1. **GHULAM MUHAMMAD IHSAN** : `2506656766`
2. **Muh. Agra Putra Davyza Chaniago** : `2506624833`
3. **ANINDYA RAIHANI HASSAN** : `2506553295`
4. **ILMAN ZIDNI** : `2506621951`
5. **JUSTIN EVAN HALIM SAPUTRA** : `2506549386`

---

## Deskripsi Aplikasi

**TitikLapar** adalah aplikasi mobile berbasis Flutter yang berfungsi sebagai **Personal Food Tracker & Papan Pengumuman Spasial** untuk menekan angka _food waste_.

Aplikasi ini berangkat dari permasalahan masyarakat, khususnya mahasiswa yang tinggal di kos dan sering menyimpan makanan di kulkas bersama. Karena jumlah makanan yang disimpan cukup banyak serta lamanya waktu penyimpanan tidak terdata dengan baik, makanan sering kali terlupakan hingga melewati tanggal kedaluwarsa.

Melalui **TitikLapar**, pengguna dapat:

- Mencatat inventori makanan pribadi dengan memasukkan nama, kategori, tanggal pembelian, tanggal kedaluwarsa, serta URL foto opsional (tanggal pembelian dan kedaluwarsa yang dikosongkan menggunakan tanggal hari ini sebagai nilai bawaan).
- Memantau sisa hari menuju tanggal kedaluwarsa secara otomatis.
- Menerima pengingat (_notification_) saat makanan mendekati masa kedaluwarsa (H-7, H-3, dan H-1).
- Mengonsumsi makanan segera atau membagikannya secara gratis melalui **Papan Berbagi** terintegrasi yang terhubung dengan peta spasial agar makanan layak konsumsi dapat diklaim oleh pengguna lain di sekitar mereka secara _peer-to-peer_, menciptakan ekosistem sirkular yang saling menguntungkan dan ramah lingkungan.

---

## Daftar Modul dan Pembagian Kerja

### 1. UserProfile

**Penanggung jawab modul**: Ghulam Muhammad Ihsan

Modul `UserProfile` berperan sebagai fondasi identitas dan pusat komunikasi antar pengguna di dalam aplikasi. Modul ini mengelola data autentikasi akun (`username`, `email`, dan kata sandi) serta kontak eksternal (nomor WhatsApp dan ID Line) yang diperlukan untuk koordinasi pengambilan makanan secara mandiri. Selain itu, `UserProfile` menyimpan preferensi lokasi bawaan (_default location_) pengguna agar tampilan peta dan perhitungan jarak/radius dapat langsung terpusat tanpa harus selalu menunggu akses GPS perangkat.

**Aktivitas pengguna**: mendaftar akun, login, logout, melihat/memperbarui kontak WhatsApp/Line dan lokasi bawaan, melihat kontak donor, serta menghapus akun.

- **Create**: Registrasi akun baru dan pembuatan profil pengguna.
- **Read**: Melihat profil sendiri dan melihat detail kontak donor (WhatsApp/Line).
- **Update**: Mengubah email, kontak WhatsApp/Line, serta lokasi bawaan.
- **Delete**: Menghapus akun beserta profil dan data terkait setelah verifikasi kata sandi.

### 2. FoodItem

**Penanggung jawab modul**: Ilman Zidni

Modul `FoodItem` mengelola inventori makanan pribadi milik pengguna. Data yang disimpan mencakup nama makanan, kategori, tanggal pembelian, tanggal kedaluwarsa, dan URL foto opsional. Sistem menghitung sisa hari menuju kedaluwarsa sebagai indikator penanda pada inventori dan acuan pembuatan pengingat. Status makanan membedakan item yang sedang tersimpan (`STORED`), sedang ditawarkan di papan berbagi (`OFFERED`), atau sudah habis (`CONSUMED`).

**Aktivitas pengguna**: mencatat makanan, mencari dan menyaring inventori, melihat detail serta sisa hari sebelum kedaluwarsa, mengubah status makanan (habis/simpan kembali), atau membagikannya melalui `SharedPost`.

- **Create**: Menambahkan item makanan beserta nama, kategori, tanggal pembelian/kedaluwarsa, dan URL foto opsional.
- **Read**: Melihat daftar dan detail makanan milik sendiri, mencari berdasarkan nama, menyaring berdasarkan status, serta melihat penanda sisa hari kedaluwarsa.
- **Update**: Mengedit informasi makanan, menandai sudah habis (`CONSUMED`), atau menyimpan kembali (`STORED`). Publikasi ke `SharedPost` otomatis mengubah status menjadi `OFFERED`.
- **Delete**: Menghapus makanan milik sendiri beserta penawaran `SharedPost` yang terkait.

### 3. SharedPost

**Penanggung jawab modul**: Justin Evan Halim Saputra

Modul `SharedPost` merepresentasikan penawaran makanan di papan berbagi. Entitas ini terhubung langsung dengan `FoodItem` dan `Location` untuk menampilkan penawaran aktif yang masih layak konsumsi (belum kedaluwarsa) pada daftar papan berbagi maupun sebagai pin pada peta. Pemisahan ini menjaga agar data inventori pribadi tidak tercampur dengan kueri penawaran publik, sekaligus menyimpan deskripsi/petunjuk pengambilan dari pendonor dan memantau status keaktifan agar penawaran segera disembunyikan saat makanan sudah diambil.

**Aktivitas pengguna**: pendonor mempublikasikan makanan yang ingin dibagikan, mengelola penawaran aktif, dan menandai penawaran selesai; pencari melihat penawaran, menyaring kategori/area, dan menghubungi pendonor.

- **Create**: Mempublikasikan `FoodItem` berstatus `STORED` ke papan berbagi dengan memilih `Location` dan mengisi deskripsi pengambilan.
- **Read**: Melihat daftar penawaran aktif (semua maupun milik sendiri), halaman detail penawaran, serta melakukan pencarian dan filter kategori.
- **Update**: Mengedit deskripsi pengambilan atau lokasi pada penawaran aktif, serta menandai penawaran sudah selesai/diambil (`complete`).
- **Delete**: Membatalkan/menghapus penawaran aktif (mengembalikan status `FoodItem` menjadi `STORED`).

Di aplikasi Flutter, **Lihat Detail** membuka detail penawaran dengan transisi foto `Hero`. Tombol **Hubungi donor** memuat WhatsApp dan ID LINE dari API agar pencari makanan dapat menyalin kontak atau membuka WhatsApp. Konfirmasi **Tandai sudah diambil** maupun **Hapus** langsung memperbarui UI secara optimistik (di kartu daftar maupun halaman detail) lalu memulihkannya otomatis jika server menolak, dan daftar/detail tetap bisa ditinjau dari _cache_ tersimpan saat perangkat kehilangan koneksi (_offline fallback_).

### 4. Location

**Penanggung jawab modul**: Anindya Raihani Hassan

Modul `Location` menangani pengelolaan titik lokasi tersimpan milik pengguna (koordinat _Latitude_, _Longitude_, dan nama area umum seperti nama kecamatan untuk menjaga privasi alamat persis) serta penyediaan data pin spasial untuk peta. Dengan normalisasi data lokasi sebagai entitas tersendiri, `SharedPost` cukup mereferensikan `Location` sehingga titik koordinat tersimpan terpusat dan daftar pin peta dapat dimuat secara ringan serta dilengkapi informasi jarak dari lokasi bawaan pengguna.

**Aktivitas pengguna**: menambahkan lokasi pengambilan (input koordinat, pencarian area melalui Nominatim, atau GPS perangkat), mengatur lokasi bawaan, dan melihat sebaran penawaran makanan di peta.

- **Create**: Menyimpan lokasi pengambilan baru milik pengguna.
- **Read**: Melihat daftar lokasi tersimpan milik sendiri serta mengambil data pin penawaran aktif (`/api/locations/pins/`) untuk ditampilkan pada peta.
- **Update**: Mengubah koordinat atau nama area lokasi yang belum direferensikan penawaran, serta menetapkan lokasi sebagai lokasi bawaan (`set_default`).
- **Delete**: Menghapus lokasi tersimpan yang tidak lagi digunakan oleh penawaran mana pun.

### 5. Notification

**Penanggung jawab modul**: Muh. Agra Putra Davyza Chaniago

Modul `Notification` menyimpan dan menampilkan riwayat pengingat makanan milik pengguna untuk makanan berstatus `STORED` atau `OFFERED` pada **H-7**, **H-3**, dan **H-1** sebelum tanggal kedaluwarsa. Setiap notifikasi mencatat pesan pengingat, waktu pembuatan, tanggal kedaluwarsa acuan, status baca (`is_read`), serta status pemrosesan email.

**Aktivitas pengguna**: melihat daftar pengingat makanan milik sendiri, memantau jumlah notifikasi yang belum dibaca, menyegarkan pengingat, dan menandai notifikasi sebagai sudah dibaca.

- **Create**: Sistem menghasilkan pengingat secara otomatis saat sisa waktu makanan mencapai 7, 3, atau 1 hari sebelum kedaluwarsa (termasuk saat sinkronisasi/refresh notifikasi).
- **Read**: Melihat daftar notifikasi milik sendiri dan jumlah pesan belum dibaca (`unread-count`).
- **Update**: Menandai notifikasi tertentu sebagai sudah dibaca (`read`).
- **Delete**: Riwayat notifikasi otomatis terhapus saat akun penerima dihapus (`CASCADE`), dan tetap tersimpan dengan referensi makanan dikosongkan (`SET_NULL`) apabila item makanan dihapus.

---

## Peran atau Aktor Pengguna Aplikasi

- **Guest (Belum Login)**:
  Dapat mengakses halaman pembuka (_landing_) serta melakukan registrasi akun baru atau masuk ke dalam aplikasi.
- **User (Setelah Login)**:
  Aktor utama aplikasi yang berperan ganda sesuai kebutuhan:
  - Sebagai **Pemilik Inventori / Pendonor**: mengelola inventori makanan pribadi (`FoodItem`), mengatur profil dan kontak (`UserProfile`), mengelola daftar lokasi (`Location`), memantau pengingat kedaluwarsa (`Notification`), serta mempublikasikan dan menyelesaikan penawaran di papan berbagi (`SharedPost`).
  - Sebagai **Pencari Makanan**: menelusuri daftar penawaran pada papan berbagi maupun peta interaktif, melihat detail makanan dan lokasi area, serta menghubungi kontak WhatsApp/Line pendonor untuk koordinasi pengambilan.
- **Admin**:
  Mengelola data pengguna serta memoderasi penawaran/pengumuman yang tidak pantas melalui panel administrasi backend Django.

**Alur Singkat Penggunaan**:
Pengguna mencatat makanan yang dibeli pada menu inventori pribadi. Ketika mendekati masa kedaluwarsa dan menerima notifikasi pengingat, jika pengguna tidak sempat menghabiskannya, makanan dapat dipublikasikan ke **Papan Berbagi** dengan memilih lokasi pengambilan. Pengguna lain dapat melihat sebaran makanan gratis tersebut melalui daftar papan berbagi atau peta interaktif, membuka detail penawaran, lalu menekan tombol kontak donor untuk berkomunikasi langsung via aplikasi pesan singkat (WhatsApp/Line). Setelah makanan berpindah tangan, pendonor menandai penawaran sebagai sudah diambil.

---

## Alur Pengintegrasian Data (Mobile Flutter & Web PWS via Django REST Framework)

Aplikasi mobile Flutter terintegrasi secara langsung dengan situs web **TitikLapar** dari Proyek Tengah Semester yang berjalan pada server PWS (`https://justin-evan-titiklapar.pws.cs.ui.ac.id/`) melalui _web service_ **Django REST Framework (DRF)**.

```text
+--------------------+     HTTP / JSON (Token Auth)     +----------------------------------+
|   Aplikasi Mobile  | <==============================> |     Backend Django + DRF (PWS)   |
|      (Flutter)     |   Authorization: Token <key>     | justin-evan-titiklapar.pws...    |
+--------------------+                                  +----------------------------------+
                                                                   ^            |
                                        HTTP / HTML / HTMX         |            v
+--------------------+ <===========================================+   +--------------------+
|   Situs Web (PWS)  |                                                 |     PostgreSQL     |
| (Django Templates) |                                                 |   (Basis Data)     |
+--------------------+                                                 +--------------------+
```

Berikut alur pengintegrasian data antara aplikasi mobile dan backend web PWS:

1. **Penyediaan Web Service dengan Django REST Framework (DRF)**
   Backend Proyek Tengah Semester mengekspos endpoint REST API di bawah prefix `/api/` menggunakan `rest_framework` dan `rest_framework.authtoken`. Seluruh pertukaran data menggunakan format JSON (`JSONRenderer`) serta mendukung paginasi terstandar (`PageNumberPagination` dengan ukuran halaman bawaan 20 item).
2. **Autentikasi & Manajemen Sesi (`TokenAuthentication` / `SessionAuthentication`)**
   - Pengguna melakukan registrasi melalui `POST /api/auth/register/` atau login melalui `POST /api/auth/login/` dari aplikasi Flutter.
   - Ketika kredensial valid, DRF mengembalikan respons JSON berisi `token`, `user_id`, dan `username`.
   - Aplikasi Flutter menyimpan token autentikasi tersebut di sesi klien dan menyertakannya pada header `Authorization: Token <token_key>` di setiap permintaan ke endpoint yang memerlukan otorisasi (`IsAuthenticated`).
   - Saat pengguna logout (`POST /api/auth/logout/`), server menghapus token pengguna dari database.

3. **Serialisasi, Validasi, dan Pemetaan Endpoint per Modul**
   Setiap modul pada backend Django menyediakan `Serializer` dan `ViewSet`/`APIView` untuk memvalidasi payload JSON dari Flutter serta mengubah objek model database menjadi respons JSON:
   - **UserProfile**:
     - `POST /api/auth/register/` — registrasi akun
     - `POST /api/auth/login/` — login dan perolehan token
     - `POST /api/auth/logout/` — logout dan penghapusan token
     - `GET / PATCH / PUT / DELETE /api/profile/` — lihat, perbarui profil/kontak/lokasi bawaan, atau hapus akun
     - `GET /api/contacts/<user_id>/` — ambil kontak donor (WhatsApp/Line)
   - **FoodItem**:
     - `GET / POST /api/foods/` — daftar inventori pribadi (mendukung pencarian & pengurutan) dan tambah makanan
     - `GET / PUT / PATCH / DELETE /api/foods/<id>/` — detail, edit, dan hapus makanan
     - `POST /api/foods/<id>/status/` — ubah status makanan (`STORED` / `CONSUMED`)
   - **SharedPost**:
     - `GET / POST /api/posts/` — daftar penawaran aktif (mendukung parameter `?mine=1`, `?category=`, pencarian, dan pengurutan) serta publikasi penawaran baru
     - `GET / PUT / PATCH / DELETE /api/posts/<id>/` — detail, perbarui deskripsi/lokasi penawaran, atau batalkan penawaran
     - `POST /api/posts/<id>/complete/` — tandai penawaran sudah diambil (`CONSUMED`)
   - **Location**:
     - `GET / POST /api/locations/` — daftar lokasi tersimpan milik sendiri dan tambah lokasi baru
     - `GET / PUT / PATCH / DELETE /api/locations/<id>/` — detail, ubah, atau hapus lokasi tersimpan
     - `POST /api/locations/<id>/set_default/` — tetapkan lokasi sebagai lokasi bawaan profil
     - `GET /api/locations/pins/` — ambil data pin penawaran aktif beserta jarak relatif terhadap lokasi bawaan untuk dirender di peta
   - **Notification**:
     - `GET /api/notifications/` — daftar notifikasi pengguna (sekaligus memicu pengecekan pengingat yang memenuhi syarat)
     - `POST /api/notifications/<id>/read/` — tandai notifikasi telah dibaca
     - `GET /api/notifications/unread-count/` — jumlah notifikasi belum dibaca
     - `POST /api/notifications/refresh/` — segarkan pembuatan pengingat akun terkait

4. **Konsumsi Data pada Aplikasi Flutter & Sinkronisasi Real-Time antar Platform**
   Aplikasi Flutter mengirimkan HTTP request (`GET`, `POST`, `PUT`, `PATCH`, `DELETE`) ke endpoint DRF di server PWS, mengurai (_parse_) payload JSON ke dalam model data Dart masing-masing modul, lalu memperbarui tampilan antarmuka secara reaktif. Karena aplikasi mobile dan situs web mengakses backend dan basis data PostgreSQL yang sama di PWS, setiap penambahan, pembaruan, publikasi penawaran, atau perubahan status dari perangkat mobile langsung tercermin di situs web, begitu pula sebaliknya.

### Sumber / Dokumentasi Public API Pendukung

1. **OpenStreetMap (OSM) & Leaflet.js**: Layanan data peta dan antarmuka peta interaktif untuk menampilkan sebaran titik lokasi penawaran makanan.
   Dokumentasi: https://leafletjs.com/reference.html
2. **Nominatim API**: Layanan geocoding OpenStreetMap untuk mengubah teks nama area/alamat menjadi koordinat spasial (_Latitude_/_Longitude_).
   Dokumentasi: https://nominatim.org/release-docs/latest/api/Overview/

---

## Pratinjau Antarmuka (Mobile & Tablet)

|                 Beranda (Mobile 390px)                 |                    Papan Berbagi (Mobile 390px)                    |
| :----------------------------------------------------: | :----------------------------------------------------------------: |
| ![Beranda Mobile](docs/screenshots/beranda_mobile.png) | ![Papan Berbagi Mobile](docs/screenshots/papan_berbagi_mobile.png) |

|                   Papan Berbagi (Tablet 2 Kolom)                   |                    Detail Penawaran (Tablet Adaptif)                     |
| :----------------------------------------------------------------: | :----------------------------------------------------------------------: |
| ![Papan Berbagi Tablet](docs/screenshots/papan_berbagi_tablet.png) | ![Detail Penawaran Tablet](docs/screenshots/detail_penawaran_tablet.png) |

---

## Tautan Desain Figma

- **Mobile App • TitikLapar (Flutter)**: https://www.figma.com/design/r3aIEwY6EmWnxDocq8Rrl3/Projek-PBP-B12?node-id=527-1384&t=aQLZfGlPqSi0R2KZ-1
  - **Design Foundations (Palette, Typography, Spacing & Elevation)**: https://www.figma.com/design/r3aIEwY6EmWnxDocq8Rrl3/Projek-PBP-B12?node-id=766-1480
  - **Atomic & Molecular Component Library**: https://www.figma.com/design/r3aIEwY6EmWnxDocq8Rrl3/Projek-PBP-B12?node-id=767-1480
  - **Organism Components & Tablet Responsive Spec**: https://www.figma.com/design/r3aIEwY6EmWnxDocq8Rrl3/Projek-PBP-B12?node-id=769-1480

---

## Tautan Deployment PWS, APK & Video Promosi

- **Tautan Situs Web (PWS)**: https://justin-evan-titiklapar.pws.cs.ui.ac.id/
- **Tautan APK (GitHub Release)**: https://github.com/Projek-PBP-B-12/ProjekUASPBP/releases/tag/v1.0.0
- **Tautan APK (Bitrise Public Install Page)**: https://app.bitrise.io/app/439b15b8-7f78-41b5-a89a-28cfd9c1fe3d/installable-artifacts/b87dcef5f17aea69/public-install-page/9cb4cb433e5342d02c5c27f601875f79
- **Tautan Video Promosi (Bonus — Mobile & Web)**: https://www.instagram.com/reel/DgsryMHz3p5/?avpt=MWl0MDJ2YXZlZjVxdQ==

---

## Menjalankan Aplikasi

Siapkan Flutter SDK dengan Dart yang memenuhi syarat di [pubspec.yaml](pubspec.yaml). Instal dependensi dari direktori repositori.

```sh
flutter pub get
```

Untuk menjalankan aplikasi di Chrome dengan backend PWS, gunakan alamat dan port berikut. Origin `http://localhost:56814` sudah diizinkan oleh PWS.

```sh
flutter run -d chrome --web-hostname=localhost --web-port=56814
```

Untuk menjalankan di Android, nyalakan emulator atau sambungkan perangkat, lihat ID perangkat dengan `flutter devices`, lalu jalankan `flutter run -d <id-perangkat>`.

Mode **Server Live** mengambil data dari REST API TitikLapar di PWS. Data inventori, penawaran, dan lokasi berasal dari input pengguna. Tamu dapat melihat contoh penawaran di Beranda. Masuk untuk membuka papan penawaran aktif atau mengelola data akun.

## Navigasi dan arsitektur Flutter

Rute utama dikelola oleh `go_router`. Untuk mendemokan deep link SharedPost di Chrome, buka `http://localhost:56814/#/sharing/<id-penawaran>` dengan ID penawaran aktif. Tamu diarahkan ke halaman Masuk, lalu kembali ke detail penawaran yang sama setelah login.

- **Presentasi** memakai layar dan widget Flutter di `lib/screens` dan `lib/widgets`. Papan Berbagi memakai satu kolom pada ponsel dan dua kolom pada layar lebar (`>= 760px`). Detail menempatkan foto di samping informasi dengan AppBar adaptif selebar `1080px` pada tablet. Foto bertransisi dengan `Hero` dari thumbnail kartu saat detail dibuka, dilengkapi animasi interaktif (`AnimatedScale`, `AnimatedSwitcher`, `AnimatedSize`) yang mengikuti pengaturan pengurangan gerakan perangkat (`disableAnimations`).
- **Aplikasi** mengelola sesi dan state di `lib/state`. Kasus penggunaan `LoadSharingMap` menggabungkan pin dari Location dengan penawaran milik sendiri dari SharedPost. [LoadSharingMap](lib/application/load_sharing_map.dart)
- **Domain dan data.** Kontrak repository di `lib/domain` digunakan untuk profil, makanan, notifikasi, lokasi, dan SharedPost (seluruh `lib/models/`, `lib/domain/`, dan `lib/application/` bebas dari import Flutter). Implementasi di `lib/services` menangani permintaan HTTP, konversi respons DRF, serta _offline cache fallback_ per sesi token di `SharedPostApi`. `AppState` menyuntikkan implementasi yang dipakai saat aplikasi berjalan dan saat diuji. [Kontrak repository](lib/domain/repositories.dart)

---

## AI_DISCLOSURE

### SharedPost_Justin Evan Halim Saputra

#### Alat, tujuan, dan ruang lingkup

Disclosure ini mencakup pekerjaan Justin Evan Halim Saputra pada modul SharedPost dan integrasinya dengan modul terkait. OpenAI Codex dan Google Antigravity (Gemini) digunakan untuk membaca kode yang sudah ada, menulis dan merevisi kode Dart, menyelaraskan navigasi `go_router` & Clean Architecture, membuat aset logo aplikasi TitikLapar, menyesuaikan tampilan Flutter (mobile & tablet), serta menjalankan analisis statis, tes regresi, dan verifikasi build APK.

Codex berkontribusi pada perubahan berikut.

- **Beranda dan akses tamu.** Menggunakan Landing Page sebagai Beranda dan menyambungkan navigasi ke sesi login. Tamu dapat melihat contoh penawaran. Daftar penawaran asli, detail, dan pembuatan penawaran memerlukan login.
- **Integrasi Flutter dan PWS.** Menghubungkan Profil, Makananku, Papan Berbagi, Peta Berbagi, Lokasi Tersimpan, dan Notifikasi melalui sesi yang sama. Implementasi memakai kontrak API Django untuk token, field JSON, serta perubahan status makanan ketika penawaran dibuat atau selesai. [Dokumentasi API TitikLapar](https://github.com/Projek-PBP-B-12/ProjekUTSPBP/blob/main/docs/api.md)
- **Papan Berbagi dan tampilan inventori.** Membantu implementasi dialog kontak donor, membedakan kontrol radius dan pengurutan dari chip kategori, menambahkan thumbnail, merapikan jarak tombol, serta menampilkan label sisa waktu seperti **Besok · H-1** dan **3 hari · H-3**.
- **Routing, caching offline, optimistic UI, dan layout tablet.** Membantu memindahkan seluruh rute utama (termasuk `/onboarding` dan autentikasi) ke `go_router`, memisahkan kontrak repository dari adapter DRF, menambahkan _offline cache fallback_ per token dan _optimistic UI + rollback_ pada kartu Papan Berbagi, menyelaraskan AppBar tablet, menambahkan logo kustom TitikLapar, dan menguji deep link yang melewati login. SharedPost mendapat layout tablet dua kolom dan animasi interaktif (`Hero`, `AnimatedScale`, `AnimatedSwitcher`, `AnimatedSize`) yang menghormati `disableAnimations`.

#### Strategi prompt dan tinjauan pengguna

Justin menentukan aturan akses dan tampilan yang diinginkan, mengirim tangkapan layar dari percobaannya, serta mengoreksi port Chrome yang terdaftar di PWS. Ia juga menyetujui penggunaan akun sementara untuk uji PWS. Codex menerapkan perbaikan dan menguji hasilnya dengan membandingkan Flutter, respons API, dan halaman Django.

| Contoh instruksi yang diparafrasakan                                                                             | Acuan pemeriksaan                                                                                                  |
| ---------------------------------------------------------------------------------------------------------------- | ------------------------------------------------------------------------------------------------------------------ |
| Jadikan Landing Page sebagai Beranda dan samakan akses tamu dengan situs web.                                    | Halaman depan publik, aturan login pada Papan Berbagi, dan respons endpoint saat permintaan dikirim tanpa token.   |
| Perbaiki foto di Makananku, daftar penawaran, dan detail penawaran. Rapikan juga jarak tombol pada layar sempit. | Tangkapan layar pengguna, respons `image_url` dan `photo_url`, serta perilaku gambar pada situs Django dan Chrome. |
| Pindahkan label waktu ke kanan atas kartu dan buat foto detail lebih tinggi.                                     | Posisi label terhadap judul dan thumbnail, serta tinggi foto di widget Detail Penawaran.                           |
| Audit SharedPost sebelum build Bitrise, terutama foto, gagal muat, dan kesesuaian alur dengan website.           | Uji peran donor dan penerima di PWS, simulasi gangguan layanan foto, dan build release lokal.                      |

#### Keterbatasan bantuan AI dan perbaikan berdasarkan temuan

| Temuan                                                                                                                                                                                                                                                                                                                                                                                                                                | Koreksi dan verifikasi                                                                                                                                                                                                                                                                                                                                                                                  |
| ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| **Kesimpulan CORS awal terlalu luas.** Codex mencoba `localhost:7357` lalu menyimpulkan akses dari Chrome belum diizinkan. Satu port uji hanya membuktikan perilaku untuk origin tersebut.                                                                                                                                                                                                                                            | Pengguna mengingatkan bahwa sebelumnya ada port yang didaftarkan. Konfigurasi Django kemudian diperiksa dan permintaan _preflight_ dikirim ulang ke PWS. Origin `http://localhost:56814` terkonfirmasi diizinkan untuk endpoint login dan penawaran.                                                                                                                                                    |
| **Perbaikan foto pertama belum mencakup semua layar.** Fallback gambar di Chrome bekerja dengan gambar uji, sementara tangkapan layar pengguna masih menunjukkan placeholder dan kartu daftar penawaran belum menyediakan tempat untuk foto.                                                                                                                                                                                          | Kartu daftar ditambah thumbnail. Kebijakan referrer Flutter Web diselaraskan dengan situs Django dan tombol **Buka foto** ditambahkan saat pemuatan inline gagal. Render ketiga komponen foto diperiksa di Chrome dengan host gambar uji yang menolak permintaan dengan referrer. Akses foto yang bergantung pada izin penyimpanan tetap mengikuti pengaturan host gambar.                              |
| **Gangguan API pin semula terlihat seperti penawaran tanpa foto.** Foto dan jarak berasal dari endpoint pin yang terpisah dari daftar penawaran.                                                                                                                                                                                                                                                                                      | Daftar tetap bisa dibuka saat endpoint pin gagal dan sekarang memberi opsi **Coba lagi**. Detail mencoba mengambil ulang pin jika belum tersedia. Tes regresi memeriksa gangguan dan pemulihan layanan.                                                                                                                                                                                                 |
| **Tampilan awal lolos di viewport yang lebih lebar, lalu overflow pada lebar 320 piksel.** Penyebabnya adalah pembagian ruang pada kartu milik sendiri dan lebar dropdown pengurutan Makananku.                                                                                                                                                                                                                                       | Badge dibatasi agar judul mendapat ruang, dan dropdown dibuat mengikuti lebar yang tersedia. Tes layar sempit juga memeriksa bahwa chip kategori dan filter memiliki jarak antarbaris. [Tes widget](test/widget_test.dart) · [Tes Papan Berbagi](test/shared_post_test.dart)                                                                                                                            |
| **Callback `setState` mengembalikan `Future` pada beberapa layar.** Saat retry pada `DetailPenawaran`, `_LoadEditor`, maupun `_refresh()` setelah menambah makanan di `MakanankuScreen`, ekspresi panah `setState(() => ...)` mengembalikan `Future` dan memicu assertion debug Flutter.                                                                                                                                              | Ditemukan melalui tes regresi _offline cache_ dan audit UI end-to-end 14 langkah langsung ke PWS. Seluruhnya diperbaiki ke blok `setState(() { ...; })` serta diverifikasi kembali dengan audit seluruh file di `lib/`.                                                                                                                                                                                 |
| **Navigasi sub-layar (`LokasiTersimpan`, `PetaBerbagi`) dan sinkronisasi lokasi bawaan setelah kembali ke formulir.** Membuka `Kelola lokasi` dari Profil/Edit Profil atau membuka `PetaBerbagi` dari `DetailPenawaran` semula masih menampilkan tombol drawer alih-alih `BackButton`, `GoRouter` memicu refresh pada perubahan non-auth `AppState`, dan dropdown `EditProfilScreen` belum otomatis menyinkronkan lokasi bawaan baru. | Diperbaiki dengan `_AuthRefreshListenable` di `app_router.dart`, parameter `?manage=1` serta `BackButton` adaptif pada `LokasiTersimpan` dan `PetaBerbagi`, serta sinkronisasi reaktif lokasi bawaan di `EditProfilScreen` dan `FormPenawaran` (ditutup oleh 2 tes regresi baru di `test/widget_test.dart`).                                                                                            |
| **Tes dengan respons tiruan memiliki batas.** Tes widget dapat memeriksa navigasi, tampilan, dan respons terhadap kegagalan. Kesesuaian data antarplatform perlu diperiksa langsung pada deployment.                                                                                                                                                                                                                                  | Akun sementara digunakan untuk memeriksa registrasi, login, lokasi bawaan, penyimpanan foto, publikasi penawaran, edit, hapus, kontak donor (tanpa kebocoran email), serta perubahan status menjadi **Sudah habis**. Data yang sama dicek melalui API dan halaman situs Django PWS (`/berbagi/`, `/berbagi/<id>/`, `/berbagi/create/`). Kedua akun uji dihapus permanen (`HTTP 204`) setelah pengujian. |

#### Bukti pengujian

- **Flutter.** Seluruh 60 tes lulus dan `dart analyze` tidak melaporkan masalah. Tes mencakup deep link saat pemulihan sesi dan setelah login, navigasi Profil ke Onboarding via `go_router`, sinkronisasi lokasi bawaan `EditProfilScreen -> Kelola lokasi`, tombol kembali `DetailPenawaran -> PetaBerbagi`, proyeksi Web Mercator `ProyeksiMercator` & peta tile OpenStreetMap pada `PetaBerbagi`, layout ponsel dan tablet (termasuk AppBar adaptif), animasi `Hero` dan mode pengurangan gerakan, _offline cache fallback_ (daftar, detail, dan isolasi per token), _optimistic UI_ + rollback pada kartu dan detail, foto penawaran, pemulihan saat layanan foto gagal, pencarian frasa, batas radius, dan pemuatan enam kartu per klik. [Tes widget](test/widget_test.dart) · [Tes Papan Berbagi](test/shared_post_test.dart) · [Tes autentikasi](test/userprofile_auth_test.dart) · [Tes profil](test/userprofile_profile_test.dart)
- **PWS dan situs Django.** Pengujian langsung memakai akun donor dan penerima sementara untuk memeriksa foto Makananku, daftar, detail, lokasi, dan kontak donor. Penawaran dihapus dan dibuat lagi untuk menguji transisi **Ditawarkan → Tersimpan** dan **Ditawarkan → Sudah habis**. Kedua akun dihapus setelah tes. Suite lokal Django terkait API dan alur aplikasi juga lulus (242 tes).
- **Perangkat dan browser.** Emulator Android digunakan untuk memeriksa Beranda dan alur tamu menuju login. Pengujian Chrome mencakup izin CORS pada port yang terdaftar dan render komponen foto dengan data uji. Alur transaksi dengan akun sementara diverifikasi langsung melalui API dan halaman Django.
- **Build lokal.** Build Flutter Web release dan Gradle `assembleRelease` berhasil. APK lokal memakai tanda tangan debug sesuai pengaturan proyek.

Untuk mengulang pemeriksaan lokal, jalankan `flutter test` dan `dart analyze` dari direktori repositori Flutter.

### Notification_Muh. Agra Putra Davyza Chaniago

#### Alat, tujuan, dan ruang lingkup

Disclosure ini mencakup pekerjaan Muh. Agra Putra Davyza Chaniago pada modul Notification, yaitu halaman Notifikasi pada aplikasi Flutter, penambahan pengingat **Hari H** pada backend Django, dan pembaruan frame Notifikasi pada desain Figma. Claude (Anthropic) digunakan untuk membaca struktur proyek dan kode yang sudah ada, menjelaskan konsep yang digunakan dalam Tutorial 7–10, memandu penulisan kode Dart secara bertahap, meninjau hasil kode sebelum commit, menulis perubahan backend beserta tesnya, serta memperbarui desain Figma melalui connector Figma.

Claude berkontribusi pada perubahan berikut.

- **Model dan integrasi badge.** Memandu pembuatan model `AppNotification` dan enum `EmailStatus` yang diselaraskan dengan `NotificationSerializer` pada Django, termasuk label **Hari H** untuk `reminder_days = 0`. Membantu mengaktifkan `StatusBadge.fromEmailStatus` yang sebelumnya masih berupa TODO. [Dokumentasi API Notification](https://github.com/Projek-PBP-B-12/ProjekUTSPBP/blob/main/notification/API.md)
- **Halaman Notifikasi.** Memandu implementasi `FutureBuilder` dengan keadaan memuat, gagal, kosong, dan berisi data sesuai pola `ProjectListScreen` pada Tutorial 10. Memandu pembuatan widget `NotificationCard`, header jumlah notifikasi belum dibaca, filter **Semua / Belum dibaca**, aksi **Tandai sudah dibaca**, dan `RefreshIndicator`. Tampilan kartu mengikuti teks dan format tanggal pada `templates/notification/list.html`.
- **Lapisan layanan.** Memandu pembuatan `NotificationApi` untuk empat endpoint `/api/notifications/` menggunakan `TitikApiClient`. Selama modul autentikasi belum tersedia, halaman menggunakan data contoh (`notification_dummy.dart`) dengan bentuk JSON yang sama dengan respons API. Penyambungan halaman ke API setelah login tersedia dikerjakan oleh Justin pada commit integrasi PWS.
- **Pengingat Hari H pada backend.** Menulis perubahan pada `notification/views.py`, `notification/models.py`, migrasi `0004_notification_reminder_hari_h`, template daftar notifikasi, perintah `send_food_reminders`, tes, dan dokumentasi agar pengingat juga dibuat pada hari kedaluwarsa dengan kalimat "kedaluwarsa hari ini".
- **Desain Figma.** Membuat frame _12 Notifikasi (implementasi Flutter)_ di samping frame lama agar desain kelompok sesuai dengan tampilan yang diimplementasikan. Frame lama tidak diubah.

#### Strategi prompt dan tinjauan pengguna

Agra meminta penjelasan terlebih dahulu dan pengerjaan bertahap agar setiap bagian kode dapat dipahami. Kode Flutter diketik sendiri oleh Agra, kemudian Agra menjalankan `dart format`, `flutter analyze`, dan pengujian di Chrome. Claude membaca berkas dan `git diff` di perangkat Agra untuk meninjau hasilnya sebelum commit. Seluruh `git add`, `commit`, `push`, dan pembuatan Pull Request dilakukan secara manual oleh Agra, dengan pemecahan menjadi 14 commit pada PR #4 (Flutter) dan empat commit fitur Hari H pada PR #44 (Django).

| Contoh instruksi yang diparafrasakan                                                             | Acuan pemeriksaan                                                                                                                                                  |
| ------------------------------------------------------------------------------------------------ | ------------------------------------------------------------------------------------------------------------------------------------------------------------------ |
| Jelaskan struktur proyek, lalu pandu pengerjaan modul secara bertahap. Commit dilakukan sendiri. | Isi berkas dan `git diff` diperiksa pada setiap langkah sebelum commit.                                                                                            |
| Sesuaikan implementasi dengan tutorial yang diberikan dan versi website yang sudah ada.          | Nama field JSON terhadap `notification/serializers.py`, teks dan format tanggal terhadap `templates/notification/list.html`, serta pola kode terhadap Tutorial 10. |
| Tambahkan pengingat pada hari kedaluwarsa (Hari H).                                              | Hasil tes Django, label "Hari H" pada halaman web, dan label pada aplikasi Flutter.                                                                                |
| Perbarui desain Figma agar sesuai dengan tampilan yang sudah diimplementasikan.                  | Tangkapan layar frame Figma dibandingkan dengan tampilan aplikasi di Chrome.                                                                                       |

Keputusan berikut ditentukan oleh Agra setelah membandingkan pilihan yang tersedia:

- Pengerjaan login ditunda dan halaman menggunakan data contoh, agar modul Notification dapat diselesaikan tanpa menunggu modul UserProfile.
- Tombol **Perbarui Pengingat** pada Figma tidak diimplementasikan, karena server sudah membuat pengingat setiap kali daftar notifikasi dibuka. Fungsi tersebut digantikan oleh `RefreshIndicator`.
- Tampilan kartu notifikasi mengikuti gaya website, bukan frame Figma sebelumnya.

#### Keterbatasan bantuan AI dan perbaikan berdasarkan temuan

| Temuan                                                                                                                                                   | Koreksi dan verifikasi                                                                                                                                                            |
| -------------------------------------------------------------------------------------------------------------------------------------------------------- | --------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| **Nama field JSON awalnya diperkirakan dari README.** Claude menyebut `food` dan `expiration_date` sebelum membaca kode backend.                         | Setelah `NotificationSerializer` pada repository website dibaca, nama yang benar adalah `food_item` dan `expiry_date`. Model diperbaiki sebelum commit pertama.                   |
| **Salinan lokal repository website belum mutakhir.** Folder lokal belum memiliki API DRF yang sudah berjalan di PWS.                                     | Kode terbaru dibaca langsung dari GitHub dan folder lokal diperbarui dengan `git pull` sebelum perubahan backend dibuat, agar tidak terjadi konflik.                              |
| **Angka `0` bernilai _False_ pada template Django.** Kondisi `{% if notification.reminder_days %}` menyebabkan label "Hari H" tidak pernah ditampilkan.  | Kondisi diganti menjadi `is not None`. Tiga tes baru ditambahkan untuk judul dan pesan Hari H, pengiriman email, dan label pada halaman. Dua tes lama disesuaikan.                |
| **Filter "Belum dibaca" tidak mengubah daftar.** Perulangan kartu masih menggunakan `daftar`, bukan hasil penyaringan `ditampilkan`.                     | Ditemukan saat peninjauan kode, diperbaiki, lalu diperiksa kembali di Chrome.                                                                                                     |
| **`dart format` pada `status_badge.dart` milik anggota lain mengubah format hampir seluruh berkas.**                                                     | Seluruh branch lain diperiksa dan tidak ada yang sedang mengubah berkas tersebut, sehingga tidak berisiko konflik. Perubahan format dicatat pada pesan commit.                    |
| **Sisa `throw UnimplementedError()` menimbulkan _dead code_, dan label tahap sempat ditampilkan sebagai "H-0".**                                         | Baris `throw` dihapus dan `categoryLabel` diubah menggunakan `switch` agar nilai `0` ditampilkan sebagai "Hari H".                                                                |
| **Lingkungan Claude tidak memiliki Flutter SDK maupun browser untuk Playwright.** Sebanyak 35 tes browser Django mengalami error di lingkungan tersebut. | `flutter analyze` dan `flutter run` dijalankan oleh Agra di perangkat lokal. Error tes browser sudah muncul sebelum perubahan dibuat sehingga tidak disebabkan oleh fitur Hari H. |

#### Bukti pengujian

- **Flutter.** `flutter analyze` dijalankan pada berkas yang diubah sebelum commit. Pengujian di Chrome mencakup tampilan empat kartu contoh (Hari H, H-1, H-3, dan H-7) beserta status baca, filter **Semua / Belum dibaca**, catatan status baca, dan aksi **Tandai sudah dibaca**.
- **Django.** Seluruh 456 tes website dijalankan, baik pada branch fitur maupun setelah digabungkan ke `main`. Semua tes lulus kecuali 35 tes browser yang memerlukan Chrome. `makemigrations --check` tidak menemukan perubahan model yang belum memiliki migrasi. Perubahan digabungkan melalui PR #44, lalu `main` digabungkan ke `pws-branch` yang memicu deployment otomatis ke PWS.
- **Figma.** Frame _12 Notifikasi (implementasi Flutter)_ diperiksa melalui tangkapan layar dan dibandingkan dengan tampilan aplikasi di Chrome.

Untuk mengulang pemeriksaan lokal, jalankan `flutter analyze` dari direktori repository Flutter dan `python manage.py test notification` dari direktori repository Django.

### Location_Anindya Raihani Hassan

#### Alat, tujuan, dan ruang lingkup

Disclosure ini mencakup pekerjaan saya pada modul **LokasiTersimpan** dan **PetaBerbagi** di cabang `feat/petaberbagi` pada aplikasi TitikLapar. Google Gemini digunakan untuk merapikan dan optimisasi kode Dart yang sudah ada, memecah komponen antarmuka menjadi widget modular agar konsisten dengan konvensi penamaan tim, serta membantu penyelesaian _merge conflict_ dengan cabang `main`.

Gemini berkontribusi pada perubahan berikut.

- **Refactoring layar Lokasi Tersimpan dan Peta Berbagi.** Menyederhanakan struktur kode pada `lib/screens/lokasi_tersimpan.dart` dan `lib/screens/peta_berbagi.dart`, termasuk penggunaan komponen standar Flutter seperti `AlertDialog` untuk konfirmasi hapus dan penyelarasan gaya penulisan dengan layar lain di repositori.
- **Modularisasi komponen UI dan penyeragaman penamaan.** Memisahkan bagian antarmuka berukuran besar ke dalam widget terpisah di `lib/widgets/` dengan pola penamaan `snake_case` berbahasa Indonesia agar selaras dengan struktur proyek tim:
  - `lib/widgets/lokasi_sheet.dart` (`FormLokasiSheet`) untuk _bottom sheet_ tambah/ubah lokasi, validasi koordinat 6 desimal, dan pencarian alamat Nominatim.
  - `lib/widgets/peta_kanvas.dart` (`KanvasPetaDepok`) untuk `CustomPainter` ilustrasi peta area Depok, Kampus UI, dan Jl. Margonda Raya.
  - `lib/widgets/komponen_peta.dart` (`ChipOverlayPeta`, `PinKlasterPeta`, dan `KartuPratinjauKlaster`) untuk _chip_ kontrol peta, marker klaster pin, serta kartu pratinjau penawaran.
- **Penyelesaian _merge conflict_ dengan branch `main`.** Membantu menggabungkan pembaruan dari `origin/main` ke `lib/screens/lokasi_tersimpan.dart` agar implementasi lengkap halaman tetap terjaga sekaligus mendukung parameter `tampilkanDrawer` yang ditambahkan di `main`.

#### Strategi prompt dan tinjauan pengguna

Saya menentukan batasan arsitektur dan konvensi proyek, mengirim tangkapan layar dari VS Code (struktur folder `lib/`, jumlah baris file, peringatan editor, dan blok konflik _merge_) serta halaman GitHub Pull Request, lalu meninjau ulang hasil refactor dan penamaan file. Seluruh eksekusi perintah Git, penyesuaian path impor, serta pemeriksaan isi akhir file dilakukan dan dikonfirmasi di lingkungan lokal.

| Contoh instruksi yang diparafrasakan                                                                                                                            | Acuan pemeriksaan                                                                                                                                        |
| --------------------------------------------------------------------------------------------------------------------------------------------------------------- | -------------------------------------------------------------------------------------------------------------------------------------------------------- |
| Ringkas kode `lokasi_tersimpan.dart` dan `peta_berbagi.dart` serta pecah ke widget terpisah dengan pola penamaan bahasa Indonesia sesuai folder `lib/widgets/`. | Tangkapan layar struktur folder proyek, keseragaman gaya dengan `papan_berbagi.dart` dan `penawaran_card.dart`, serta jumlah baris tiap file di VS Code. |
| Selesaikan status _Can't automatically merge_ pada Pull Request dan gabungkan blok konflik pada `lib/screens/lokasi_tersimpan.dart`.                            | Tangkapan layar kedua blok konflik (`HEAD` vs `origin/main`), keberadaan parameter `tampilkanDrawer`, dan teks keseluruhan file akhir sebelum _commit_.  |

#### Keterbatasan bantuan AI dan perbaikan berdasarkan temuan

| Temuan                                                                                                                                                                                                                                                                                                                        | Koreksi dan verifikasi                                                                                                                                                                                                                                                                                                                                               |
| ----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- | -------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| **Konflik _merge_ dengan `origin/main` terjadi di dua bagian berbeda pada `lokasi_tersimpan.dart`.** Pada tangkapan layar pertama hanya terlihat konflik bagian `Scaffold`/`Placeholder()`, sementara bagian atas file ternyata menyimpan deklarasi `final bool tampilkanDrawer` dan dua baris `import` duplikat dari `main`. | Pengguna memeriksa baris 1–35 dan membagikan tangkapan layar konflik kedua. Konstruktor digabungkan menjadi `const LokasiTersimpan({super.key, this.tampilkanDrawer = true})`, `drawer` diubah menjadi `widget.tampilkanDrawer ? LeftDrawer() : null`, `Placeholder()` beserta impor duplikat dihapus, lalu isi lengkap file diverifikasi ulang sebelum di-_commit_. |

### UserProfile_Ghulam Muhammad Ihsan

#### Alat, tujuan, dan ruang lingkup

Disclosure ini mencakup pekerjaan saya (Ghulam Muhammad Ihsan) pada modul **UserProfile** (autentikasi, manajemen sesi, profil, edit profil, hapus akun, pengaturan server/mode demo, dan kontak donor) di branch `ghulam/userprofile` (PR #9 dan PR #11), serta penyusunan desain awal layar mobile dan halaman komponen `Mobile App • Komponen` pada file Figma `Projek-PBP-B12`. Google Antigravity (beserta integrasi Figma MCP) digunakan untuk membaca struktur repositori dan perubahan PR anggota lain, menyusun serta merevisi kode Dart dan tes widget/unit, membuat serta mengaudit komponen reusable di Figma, dan menjalankan analisis statis serta pengujian lokal.

Antigravity berkontribusi pada perubahan berikut.

- **Fondasi model, sesi, dan autentikasi (PR #9, commit `a87bf70`).** Membantu implementasi model `UserProfile` dan `DonorContact`, konfigurasi endpoint (`lib/services/api_config.dart`), penyimpanan sesi (`lib/services/session_storage.dart`), lapisan layanan `UserProfileApi` dan `UserProfileDemo`, state sesi pada `lib/state/app_state.dart`, serta layar `LandingPage`, `LoginScreen`, `RegisterScreen`, `ServerSettingsSheet`, dan widget `TitikBrand`. [Dokumentasi API TitikLapar](https://github.com/Projek-PBP-B-12/ProjekUTSPBP/blob/main/docs/api.md)
- **Halaman profil, edit profil, hapus akun, dan kontak donor (PR #11, commit `8c618c3`).** Membantu implementasi `lib/screens/profil.dart`, `lib/screens/profile/edit_profil_screen.dart`, `lib/screens/profile/delete_account_sheet.dart`, serta `lib/widgets/donor_contact_sheet.dart` untuk menampilkan kontak WhatsApp/ID Line pendonor dengan tombol salin tanpa menampilkan alamat email pribadi.
- **Pengujian modul `UserProfile`.** Membantu menyusun tes unit dan widget pada `test/userprofile_auth_test.dart` dan `test/userprofile_profile_test.dart` untuk alur login/registrasi, mode server/demo, profil, ubah data profil, salin kontak donor, dan hapus akun.
- **Desain dan sistem komponen mobile di Figma.** Membantu menyusun prototipe layar mobile (`390×844`) di `Mobile App • TitikLapar (Flutter)` (`527:1384`) lalu membuat halaman khusus [`Mobile App • Komponen`](https://www.figma.com/design/r3aIEwY6EmWnxDocq8Rrl3/Projek-PBP-B12?node-id=782-1384) yang sejajar dengan halaman komponen web (`TitikLapar • Komponen`). Halaman ini berisi 20 master komponen pelengkap (15 `COMPONENT_SET` dan 5 `COMPONENT`, total 46 varian) yang terikat ke Figma Variables serta [`TitikLapar Mobile / Component Guide`](https://www.figma.com/design/r3aIEwY6EmWnxDocq8Rrl3/Projek-PBP-B12?node-id=787-1384).

#### Strategi prompt dan tinjauan pengguna

Saya membagi pengerjaan modul menjadi dua tahap agar perubahan tetap terkendali saat dikerjakan paralel dengan tim: tahap pertama (PR #9) fokus pada model, layanan API, sesi, dan autentikasi, sedangkan tahap kedua (PR #11) fokus pada profil, edit profil, hapus akun, dan kontak donor. Setiap kali ada PR anggota lain yang baru di-merge ke `main`, saya meminta pengecekan ulang dan penyesuaian terhadap commit terbaru sebelum melakukan push. Saya juga memastikan berkas bersama seperti `README.md`, halaman Figma web, dan komponen rekan tim tidak ikut diubah atau tertimpa. Seluruh pengelolaan branch, commit, push ke GitHub, serta pengecekan berkas lokal (termasuk mengunduh ulang folder proyek yang sempat ter-offload iCloud Drive) saya lakukan sendiri.

| Contoh instruksi yang diparafrasakan                                                                           | Acuan pemeriksaan                                                                                                                                           |
| -------------------------------------------------------------------------------------------------------------- | ----------------------------------------------------------------------------------------------------------------------------------------------------------- |
| Pastikan `README.md` tidak ikut berubah di luar cakupan modul `UserProfile`.                                   | Output `git status` dan daftar berkas pada commit sebelum push.                                                                                             |
| Cek PR terbaru yang baru di-merge (termasuk PR #9 dan PR #10 `feat/petaberbagi`), lalu sesuaikan kode lokal.   | Hash commit terbaru di `origin/main` (`e0eaa6b`, `409e128`), tipe data pada `AppState` dan `SavedLocation`, serta hasil `flutter analyze` dan `flutter test`. |
| Lanjutkan penyesuaian untuk commit kedua sebelum saya push ke branch `ghulam/userprofile`.                     | Daftar 10 berkas pada commit `8c618c3`, kecocokan dengan hasil merge PR #9 dan #10, serta tes autentikasi dan profil.                                       |
| Buat halaman komponen mobile di Figma seperti versi website (`TitikLapar • Komponen`) tanpa merusak yang lama. | Perbandingan dengan `TitikLapar • Komponen` (`8:12`), keutuhan section `05`–`07` pada `527:1384`, audit otomatis, dan tangkapan layar hasil render.         |

Keputusan berikut saya tentukan selama pengerjaan dan integrasi:

- Memecah submisi `UserProfile` menjadi PR #9 (14 berkas) dan PR #11 (10 berkas) alih-alih satu PR besar agar lebih mudah digabungkan tanpa konflik.
- Menjaga 12 komponen inti `TitikLapar / *` (38 varian) yang sudah dibuat rekan tim pada section `06`–`07` halaman `Mobile App • TitikLapar (Flutter)` tetap di tempatnya, lalu memanggilnya ulang sebagai _live instance_ di `TitikLapar Mobile / Component Guide` bersama 20 komponen baru (46 varian) agar tetap satu sumber (_single source of truth_) tanpa duplikasi.
- Tidak menimpa frame `12 Notifikasi (implementasi Flutter)` maupun komponen lama yang masih dipakai oleh layar mobile (`Mobile/StatusBar` dan `Mobile/BrandHeader`).

#### Keterbatasan bantuan AI dan perbaikan berdasarkan temuan

| Temuan                                                                                                                                                                                                                                  | Koreksi dan verifikasi                                                                                                                                                                                                    |
| --------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| **Potensi konflik `add/add` pada `lib/widgets/titik_text_field.dart` dengan PR #10 (`feat/petaberbagi`).** Kedua branch sama-sama menambahkan berkas widget input teks yang sama sebelum merge.                                         | Isi `lib/widgets/titik_text_field.dart` diselaraskan sama persis dengan versi `feat/petaberbagi` (SHA-1 `93c8f9bf1923eccef4428c2aa38be81274481686`), sehingga PR #9 (`409e128`) bergabung setelah PR #10 (`e0eaa6b`) tanpa konflik. |
| **Perbedaan kontrak state `AppState` dan `UserProfile` setelah PR #9 dan PR #10 masuk ke `main`.** Commit kedua (`8c618c3`) masih perlu diselaraskan dengan model `SavedLocation`, `profile` non-null + `hasProfile`, dan `String? defaultLocationId`. | Dilakukan sinkronisasi ulang terhadap hasil merge PR #9 dan #10 beserta fallback `AppStateScope` sebelum PR #11 (`dc480fb`) dibuka. Seluruh 10 berkas lolos `flutter analyze` tanpa peringatan.                           |
| **Peringatan linter, cabang mati, dan kegagalan awal pada widget test.** Ditemukan `dangling_library_doc_comments` di `lib/models/user_profile.dart:1`, cabang `allowLogout` tidak terpakai di `test/userprofile_auth_test.dart`, tombol `EditProfilScreen` belum ter-render di `ListView` saat tes, tombol `LandingPage` di luar layar saat tap, serta tes salin kontak di `DonorContactSheet` belum me-mock clipboard. | Doc comment dan cabang mati dihapus, `EditProfilScreen` diubah ke `SingleChildScrollView` + `Column`, `ensureVisible` ditambahkan pada tes `LandingPage`, dan `SystemChannels.platform` di-mock untuk `Clipboard.setData`. |
| **Teks multi-baris di Figma sempat tumpang tindih pada render pertama `Mobile App • Komponen`.** Sebanyak 102 node teks terkunci ke tinggi `10px` (`textAutoResize = 'NONE'`) karena `resize(w, 10)` dipanggil setelah `textAutoResize = 'HEIGHT'`, dan badge ringkasan header sempat tertulis `85 Varian` alih-alih `84 Varian`. | Ditemukan lewat pengecekan tangkapan layar QA visual. Urutan diubah agar `textAutoResize = 'HEIGHT'` dijalankan setelah `resize()`, container auto-layout di-set ulang ke _hug_, badge diperbaiki ke `84 Varian`, lalu dicek ulang lewat audit otomatis dan screenshot kedua (`0` overlap, `0` overflow). |
| **Berkas proyek lokal di iCloud Drive sempat ter-offload (`compressed,dataless`).** Sebagian berkas tidak terbaca penuh saat sinkronisasi PR di lingkungan lokal.                                                                       | Folder proyek diunduh ulang secara manual melalui Finder hingga `0` berkas berstatus _dataless_ sebelum pengujian dan commit dijalankan.                                                                                  |
| **Cakupan pengujian modul saat PR #9 dan PR #11 masih memakai mode demo/mock.** Perilaku integrasi lintas rute setelah merge tidak seluruhnya tertangkap oleh tes modul terisolasi (mis. sinkronisasi reaktif dropdown lokasi bawaan di `EditProfilScreen` saat kembali dari `Kelola lokasi`). | Pengujian lanjutan terhadap deployment PWS dan perbaikan sinkronisasi lokasi bawaan serta tombol kembali sub-layar ikut dirapikan pada PR integrasi tim berikutnya (PR #12, `64cf21f`).                                  |

#### Bukti pengujian

- **Flutter (PR #9 — `a87bf70`).** `flutter analyze` bersih pada 14 berkas yang diubah dan 35/35 tes lulus sebelum di-merge (`409e128`).
- **Flutter (PR #11 — `8c618c3`).** `flutter analyze` melaporkan _No issues found!_ pada seluruh 10 berkas yang diubah dan 42/42 tes lulus (`00:07 +42: All tests passed!`) sebelum di-merge (`dc480fb`). [Tes autentikasi](test/userprofile_auth_test.dart) · [Tes profil](test/userprofile_profile_test.dart)
- **Figma (`Mobile App • Komponen` — `782:1384`).** Audit otomatis pasca-perbaikan mengonfirmasi 20 master komponen baru (15 `COMPONENT_SET`, 5 `COMPONENT`, 46 varian), 75 _live instance_ dari 32 master unik (84 varian total termasuk 12 master pada `527:1384`), `0` varian tumpang tindih, `0` overflow, `0` komponen tanpa deskripsi, dan `0` node teks dengan `textAutoResize = 'NONE'`. Seluruh section juga diverifikasi ulang lewat screenshot render.

Untuk mengulang pemeriksaan lokal, jalankan `flutter analyze` dan `flutter test test/userprofile_auth_test.dart test/userprofile_profile_test.dart` dari direktori repositori Flutter.
