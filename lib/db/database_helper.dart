import 'package:path/path.dart' as p;
import 'package:sqflite_common/sqlite_api.dart';

import '../utils/format.dart';
import 'bisnis.dart';
import 'db_factory.dart';
import 'produk.dart';
import 'tabungan.dart';
import 'transaksi.dart';
import 'transaksi_usaha.dart';

/// Database SQLite lokal di HP — pengganti MySQL di XAMPP.
/// Struktur tabel sama dengan versi web: admin, pemasukan, pengeluaran.
class DatabaseHelper {
  DatabaseHelper._();
  static final DatabaseHelper instance = DatabaseHelper._();

  Database? _db;

  Future<Database> get database async {
    return _db ??= await _open();
  }

  Future<Database> _open() async {
    final factory = pilihDatabaseFactory();
    final dir = await folderDatabase(factory);
    return factory.openDatabase(
      p.join(dir, 'fintrack.db'),
      options: OpenDatabaseOptions(
      version: 5,
      onConfigure: (db) => db.execute('PRAGMA foreign_keys = ON'),
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE admin (
            id_admin      INTEGER PRIMARY KEY AUTOINCREMENT,
            username      TEXT NOT NULL UNIQUE COLLATE NOCASE,
            password_hash TEXT NOT NULL,
            salt          TEXT NOT NULL,
            created_at    TEXT NOT NULL
          )
        ''');
        await db.execute('''
          CREATE TABLE pemasukan (
            id_pemasukan INTEGER PRIMARY KEY AUTOINCREMENT,
            tanggal      TEXT NOT NULL,
            deskripsi    TEXT,
            jumlah       REAL NOT NULL,
            sumber       TEXT NOT NULL,
            id_admin     INTEGER NOT NULL
                         REFERENCES admin(id_admin) ON DELETE CASCADE
          )
        ''');
        await db.execute('''
          CREATE TABLE pengeluaran (
            id_pengeluaran INTEGER PRIMARY KEY AUTOINCREMENT,
            tanggal        TEXT NOT NULL,
            deskripsi      TEXT,
            jumlah         REAL NOT NULL,
            kategori       TEXT NOT NULL,
            id_admin       INTEGER NOT NULL
                           REFERENCES admin(id_admin) ON DELETE CASCADE
          )
        ''');
        await _buatTabelKategori(db);
        await _buatTabelUsaha(db);
        await _buatTabelTabungan(db);
        await _buatTabelBisnis(db);
        await _buatTabelProduk(db);
        await db.execute(
            'CREATE INDEX idx_pemasukan_admin ON pemasukan(id_admin, tanggal)');
        await db.execute(
            'CREATE INDEX idx_pengeluaran_admin ON pengeluaran(id_admin, tanggal)');
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          await _buatTabelKategori(db);
        }
        if (oldVersion < 3) {
          await _buatTabelUsaha(db);
        }
        if (oldVersion < 4) {
          await _buatTabelTabungan(db);
        }
        if (oldVersion < 5) {
          await _buatTabelBisnis(db);
          await _buatTabelProduk(db);
        }
      },
      ),
    );
  }

  Future<void> _buatTabelKategori(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS kategori (
        id_kategori INTEGER PRIMARY KEY AUTOINCREMENT,
        id_admin    INTEGER NOT NULL
                    REFERENCES admin(id_admin) ON DELETE CASCADE,
        jenis       TEXT NOT NULL,
        nama        TEXT NOT NULL COLLATE NOCASE,
        UNIQUE(id_admin, jenis, nama)
      )
    ''');
  }

  /// Tabel tabungan pribadi: daftar kantong dan catatan setor/tarik.
  /// Setor/tarik tidak dihitung sebagai pemasukan/pengeluaran.
  Future<void> _buatTabelTabungan(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS tabungan (
        id_tabungan INTEGER PRIMARY KEY AUTOINCREMENT,
        nama        TEXT NOT NULL,
        target      REAL,
        ikon        TEXT NOT NULL DEFAULT 'dompet',
        dibuat      TEXT NOT NULL,
        id_admin    INTEGER NOT NULL
                    REFERENCES admin(id_admin) ON DELETE CASCADE
      )
    ''');
    await db.execute('''
      CREATE TABLE IF NOT EXISTS tabungan_transaksi (
        id_setoran  INTEGER PRIMARY KEY AUTOINCREMENT,
        id_tabungan INTEGER NOT NULL
                    REFERENCES tabungan(id_tabungan) ON DELETE CASCADE,
        tanggal     TEXT NOT NULL,
        jenis       TEXT NOT NULL,
        jumlah      REAL NOT NULL,
        catatan     TEXT,
        id_admin    INTEGER NOT NULL
                    REFERENCES admin(id_admin) ON DELETE CASCADE
      )
    ''');
    await db.execute(
        'CREATE INDEX IF NOT EXISTS idx_tabungan_admin ON tabungan(id_admin)');
    await db.execute(
        'CREATE INDEX IF NOT EXISTS idx_setoran_tabungan ON tabungan_transaksi(id_tabungan, tanggal)');
  }

  /// Tabel catatan usaha (UMKM). Terpisah dari pemasukan/pengeluaran pribadi
  /// supaya saldo pribadi dan laporan CSV-nya tidak tercampur.
  Future<void> _buatTabelUsaha(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS usaha_transaksi (
        id_usaha     INTEGER PRIMARY KEY AUTOINCREMENT,
        tanggal      TEXT NOT NULL,
        jenis        TEXT NOT NULL,
        item         TEXT NOT NULL,
        kategori     TEXT NOT NULL,
        qty          REAL NOT NULL DEFAULT 1,
        harga_satuan REAL NOT NULL,
        jumlah       REAL NOT NULL,
        catatan      TEXT,
        id_admin     INTEGER NOT NULL
                     REFERENCES admin(id_admin) ON DELETE CASCADE
      )
    ''');
    await db.execute(
        'CREATE INDEX IF NOT EXISTS idx_usaha_admin ON usaha_transaksi(id_admin, tanggal)');
  }

  // ===================== KATEGORI =====================

  /// Daftar kategori per jenis transaksi. Jika belum ada di DB, isi dengan bawaan.
  Future<List<String>> daftarKategori(int idAdmin, JenisTransaksi jenis) async {
    final db = await database;
    final j = jenis.name;
    var rows = await db.query(
      'kategori',
      columns: ['nama'],
      where: 'id_admin = ? AND jenis = ?',
      whereArgs: [idAdmin, j],
      orderBy: 'id_kategori ASC',
    );
    if (rows.isEmpty) {
      final bawaan =
          jenis == JenisTransaksi.pemasukan ? kategoriPemasukan : kategoriPengeluaran;
      final batch = db.batch();
      for (final nama in bawaan) {
        batch.insert(
          'kategori',
          {'id_admin': idAdmin, 'jenis': j, 'nama': nama},
          conflictAlgorithm: ConflictAlgorithm.ignore,
        );
      }
      await batch.commit(noResult: true);
      rows = await db.query(
        'kategori',
        columns: ['nama'],
        where: 'id_admin = ? AND jenis = ?',
        whereArgs: [idAdmin, j],
        orderBy: 'id_kategori ASC',
      );
    }
    return rows.map((r) => r['nama'] as String).toList();
  }

  Future<void> tambahKategori(
      int idAdmin, JenisTransaksi jenis, String nama) async {
    final db = await database;
    await db.insert(
      'kategori',
      {'id_admin': idAdmin, 'jenis': jenis.name, 'nama': nama.trim()},
      conflictAlgorithm: ConflictAlgorithm.ignore,
    );
  }

  Future<void> hapusKategori(
      int idAdmin, JenisTransaksi jenis, List<String> daftarNama) async {
    if (daftarNama.isEmpty) return;
    final db = await database;
    final placeholders = List.filled(daftarNama.length, '?').join(', ');
    await db.delete(
      'kategori',
      where: 'id_admin = ? AND jenis = ? AND nama IN ($placeholders)',
      whereArgs: [idAdmin, jenis.name, ...daftarNama],
    );
  }

  // ===================== ADMIN =====================

  Future<Map<String, Object?>?> cariAdmin(String username) async {
    final db = await database;
    final rows = await db.query('admin',
        where: 'username = ?', whereArgs: [username], limit: 1);
    return rows.isEmpty ? null : rows.first;
  }

  Future<Map<String, Object?>?> cariAdminById(int idAdmin) async {
    final db = await database;
    final rows = await db.query('admin',
        where: 'id_admin = ?', whereArgs: [idAdmin], limit: 1);
    return rows.isEmpty ? null : rows.first;
  }

  Future<int> tambahAdmin(String username, String hash, String salt) async {
    final db = await database;
    return db.insert('admin', {
      'username': username,
      'password_hash': hash,
      'salt': salt,
      'created_at': DateTime.now().toIso8601String(),
    });
  }

  // ===================== USAHA (UMKM) =====================

  Map<String, Object?> _usahaKeMap(TransaksiUsaha t, int idAdmin) => {
        'tanggal': tanggalDb(t.tanggal),
        'jenis': t.jenis.name,
        'item': t.item,
        'kategori': t.kategori,
        'qty': t.qty,
        'harga_satuan': t.hargaSatuan,
        'jumlah': t.total,
        'catatan': t.catatan,
        'id_admin': idAdmin,
      };

  Future<int> tambahUsaha(TransaksiUsaha t, int idAdmin) async {
    final db = await database;
    return db.insert('usaha_transaksi', _usahaKeMap(t, idAdmin));
  }

  Future<void> hapusUsaha(TransaksiUsaha t, int idAdmin) async {
    final db = await database;
    await db.delete('usaha_transaksi',
        where: 'id_usaha = ? AND id_admin = ?', whereArgs: [t.id, idAdmin]);
  }

  /// Catatan usaha, terbaru dulu. [bulan] format "yyyy-MM" (opsional),
  /// [limit] membatasi jumlah baris (opsional).
  Future<List<TransaksiUsaha>> daftarUsaha(int idAdmin,
      {String? bulan, int? limit}) async {
    final db = await database;
    final rows = await db.rawQuery('''
      SELECT id_usaha AS id, jenis, tanggal, item, kategori, qty,
             harga_satuan, jumlah, catatan
        FROM usaha_transaksi
       WHERE id_admin = ?${bulan != null ? ' AND substr(tanggal, 1, 7) = ?' : ''}
       ORDER BY tanggal DESC, id_usaha DESC${limit != null ? ' LIMIT $limit' : ''}
    ''', [idAdmin, if (bulan != null) bulan]);
    return rows.map(TransaksiUsaha.fromRow).toList();
  }

  /// Omzet dan biaya per bulan untuk [jumlahBulan] bulan terakhir (grafik).
  Future<List<TitikUsaha>> trenUsaha(int idAdmin, {int jumlahBulan = 6}) async {
    final db = await database;
    final rows = await db.rawQuery('''
      SELECT substr(tanggal, 1, 7) AS bln, jenis, SUM(jumlah) AS total
        FROM usaha_transaksi WHERE id_admin = ? GROUP BY bln, jenis
    ''', [idAdmin]);
    final omzet = <String, double>{};
    final biaya = <String, double>{};
    for (final r in rows) {
      final peta = r['jenis'] == 'penjualan' ? omzet : biaya;
      peta[r['bln'] as String] = (r['total'] as num).toDouble();
    }
    final now = DateTime.now();
    final hasil = <TitikUsaha>[];
    for (var i = jumlahBulan - 1; i >= 0; i--) {
      final bulan = DateTime(now.year, now.month - i, 1);
      final key = kunciBulan(bulan);
      hasil.add(TitikUsaha(bulan, omzet[key] ?? 0, biaya[key] ?? 0));
    }
    return hasil;
  }

  // ===================== TABUNGAN =====================

  Future<int> tambahTabungan(
      int idAdmin, String nama, double? target, String ikon) async {
    final db = await database;
    return db.insert('tabungan', {
      'nama': nama.trim(),
      'target': (target != null && target > 0) ? target : null,
      'ikon': ikon,
      'dibuat': DateTime.now().toIso8601String(),
      'id_admin': idAdmin,
    });
  }

  /// Menghapus tabungan beserta seluruh riwayat setor/tariknya. Uangnya
  /// otomatis kembali menjadi saldo bebas.
  Future<void> hapusTabungan(int idAdmin, int idTabungan) async {
    final db = await database;
    await db.delete('tabungan',
        where: 'id_tabungan = ? AND id_admin = ?',
        whereArgs: [idTabungan, idAdmin]);
  }

  /// Semua tabungan beserta jumlah yang terkumpul (setor - tarik).
  Future<List<Tabungan>> daftarTabungan(int idAdmin) async {
    final db = await database;
    final rows = await db.rawQuery('''
      SELECT t.id_tabungan AS id, t.nama, t.target, t.ikon,
             COALESCE(SUM(CASE s.jenis
                            WHEN 'setor' THEN s.jumlah
                            WHEN 'tarik' THEN -s.jumlah
                            ELSE 0 END), 0) AS terkumpul
        FROM tabungan t
        LEFT JOIN tabungan_transaksi s ON s.id_tabungan = t.id_tabungan
       WHERE t.id_admin = ?
       GROUP BY t.id_tabungan
       ORDER BY t.id_tabungan ASC
    ''', [idAdmin]);
    return rows.map(Tabungan.fromRow).toList();
  }

  Future<int> tambahSetoran(SetoranTabungan s, int idAdmin) async {
    final db = await database;
    return db.insert('tabungan_transaksi', {
      'id_tabungan': s.idTabungan,
      'tanggal': tanggalDb(s.tanggal),
      'jenis': s.jenis.name,
      'jumlah': s.jumlah,
      'catatan': s.catatan,
      'id_admin': idAdmin,
    });
  }

  Future<void> hapusSetoran(int idSetoran, int idAdmin) async {
    final db = await database;
    await db.delete('tabungan_transaksi',
        where: 'id_setoran = ? AND id_admin = ?',
        whereArgs: [idSetoran, idAdmin]);
  }

  /// Riwayat setor/tarik satu tabungan, terbaru dulu.
  Future<List<SetoranTabungan>> daftarSetoran(
      int idTabungan, int idAdmin) async {
    final db = await database;
    final rows = await db.rawQuery('''
      SELECT id_setoran AS id, id_tabungan, jenis, tanggal, jumlah, catatan
        FROM tabungan_transaksi
       WHERE id_tabungan = ? AND id_admin = ?
       ORDER BY tanggal DESC, id_setoran DESC
    ''', [idTabungan, idAdmin]);
    return rows.map(SetoranTabungan.fromRow).toList();
  }

  /// Setor/tarik semua tabungan dalam satu bulan "yyyy-MM", terbaru dulu,
  /// beserta nama tabungannya (untuk tab Riwayat).
  Future<List<(SetoranTabungan, String)>> daftarSetoranBulan(
      int idAdmin, String bulan) async {
    final db = await database;
    final rows = await db.rawQuery('''
      SELECT s.id_setoran AS id, s.id_tabungan, s.jenis, s.tanggal, s.jumlah,
             s.catatan, t.nama
        FROM tabungan_transaksi s
        JOIN tabungan t ON t.id_tabungan = s.id_tabungan
       WHERE s.id_admin = ? AND substr(s.tanggal, 1, 7) = ?
       ORDER BY s.tanggal DESC, s.id_setoran DESC
    ''', [idAdmin, bulan]);
    return [
      for (final r in rows) (SetoranTabungan.fromRow(r), r['nama'] as String),
    ];
  }

  /// Total uang di semua tabungan (setor - tarik). [bulan] "yyyy-MM" (opsional)
  /// untuk hanya menghitung gerakan di bulan itu.
  Future<double> totalTabungan(int idAdmin, {String? bulan}) async {
    final db = await database;
    final rows = await db.rawQuery('''
      SELECT COALESCE(SUM(CASE jenis
                            WHEN 'setor' THEN jumlah
                            WHEN 'tarik' THEN -jumlah
                            ELSE 0 END), 0) AS total
        FROM tabungan_transaksi
       WHERE id_admin = ?${bulan != null ? ' AND substr(tanggal, 1, 7) = ?' : ''}
    ''', [idAdmin, if (bulan != null) bulan]);
    return (rows.first['total'] as num).toDouble();
  }

  // ----- Kategori usaha -----
  // Memakai tabel `kategori` yang sama dengan pribadi, dibedakan lewat kolom
  // `jenis` ('penjualan' / 'biaya'), jadi tidak bercampur dengan kategori
  // pribadi ('pemasukan' / 'pengeluaran').

  /// Daftar kategori usaha. Jika belum ada di DB, diisi dengan bawaan.
  Future<List<String>> daftarKategoriUsaha(
      int idAdmin, JenisUsaha jenis) async {
    final db = await database;
    final j = jenis.name;
    Future<List<Map<String, Object?>>> baca() => db.query(
          'kategori',
          columns: ['nama'],
          where: 'id_admin = ? AND jenis = ?',
          whereArgs: [idAdmin, j],
          orderBy: 'id_kategori ASC',
        );

    var rows = await baca();
    if (rows.isEmpty) {
      final bawaan = jenis == JenisUsaha.penjualan
          ? kategoriPenjualanUsaha
          : kategoriBiayaUsaha;
      final batch = db.batch();
      for (final nama in bawaan) {
        batch.insert(
          'kategori',
          {'id_admin': idAdmin, 'jenis': j, 'nama': nama},
          conflictAlgorithm: ConflictAlgorithm.ignore,
        );
      }
      await batch.commit(noResult: true);
      rows = await baca();
    }
    return rows.map((r) => r['nama'] as String).toList();
  }

  Future<void> tambahKategoriUsaha(
      int idAdmin, JenisUsaha jenis, String nama) async {
    final db = await database;
    await db.insert(
      'kategori',
      {'id_admin': idAdmin, 'jenis': jenis.name, 'nama': nama.trim()},
      conflictAlgorithm: ConflictAlgorithm.ignore,
    );
  }

  /// Menghapus kategori dari daftar pilihan. Catatan usaha lama yang sudah
  /// memakai kategori itu tidak ikut terhapus.
  Future<void> hapusKategoriUsaha(
      int idAdmin, JenisUsaha jenis, List<String> daftarNama) async {
    if (daftarNama.isEmpty) return;
    final db = await database;
    final placeholders = List.filled(daftarNama.length, '?').join(', ');
    await db.delete(
      'kategori',
      where: 'id_admin = ? AND jenis = ? AND nama IN ($placeholders)',
      whereArgs: [idAdmin, jenis.name, ...daftarNama],
    );
  }

  // ===================== BISNIS (UMKM) =====================

  /// Data usaha. Satu akun memiliki satu usaha (nama, jenis, slogan).
  Future<void> _buatTabelBisnis(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS bisnis (
        id_bisnis INTEGER PRIMARY KEY AUTOINCREMENT,
        id_admin  INTEGER NOT NULL UNIQUE
                  REFERENCES admin(id_admin) ON DELETE CASCADE,
        nama      TEXT NOT NULL,
        jenis     TEXT NOT NULL,
        slogan    TEXT,
        dibuat    TEXT NOT NULL
      )
    ''');
  }

  /// Produk / barang dagangan beserta stok dan gambarnya (BLOB).
  Future<void> _buatTabelProduk(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS produk (
        id_produk INTEGER PRIMARY KEY AUTOINCREMENT,
        id_admin  INTEGER NOT NULL
                  REFERENCES admin(id_admin) ON DELETE CASCADE,
        nama      TEXT NOT NULL,
        harga     INTEGER NOT NULL,
        stok      INTEGER NOT NULL DEFAULT 0,
        gambar    BLOB,
        dibuat    TEXT NOT NULL
      )
    ''');
    await db.execute(
        'CREATE INDEX IF NOT EXISTS idx_produk_admin ON produk(id_admin)');
  }

  /// Usaha milik akun ini, atau null jika belum dibuat.
  Future<Bisnis?> ambilBisnis(int idAdmin) async {
    final db = await database;
    final rows = await db.query('bisnis',
        where: 'id_admin = ?', whereArgs: [idAdmin], limit: 1);
    return rows.isEmpty ? null : Bisnis.fromRow(rows.first);
  }

  Future<void> buatBisnis(int idAdmin,
      {required String nama, required String jenis, String slogan = ''}) async {
    final db = await database;
    await db.insert('bisnis', {
      'id_admin': idAdmin,
      'nama': nama.trim(),
      'jenis': jenis.trim(),
      'slogan': slogan.trim(),
      'dibuat': DateTime.now().toIso8601String(),
    });
  }

  // ===================== PRODUK & STOK =====================

  /// Semua produk milik akun ini, urut abjad.
  Future<List<Produk>> daftarProdukUsaha(int idAdmin) async {
    final db = await database;
    final rows = await db.query('produk',
        where: 'id_admin = ?',
        whereArgs: [idAdmin],
        orderBy: 'nama COLLATE NOCASE ASC');
    return rows.map(Produk.fromRow).toList();
  }

  Future<int> tambahProduk(Produk p, int idAdmin) async {
    final db = await database;
    return db.insert('produk', {
      'id_admin': idAdmin,
      'nama': p.nama.trim(),
      'harga': p.harga,
      'stok': p.stok,
      'gambar': p.gambar,
      'dibuat': DateTime.now().toIso8601String(),
    });
  }

  Future<void> ubahProduk(Produk p, int idAdmin) async {
    final db = await database;
    await db.update(
      'produk',
      {
        'nama': p.nama.trim(),
        'harga': p.harga,
        'stok': p.stok,
        'gambar': p.gambar,
      },
      where: 'id_produk = ? AND id_admin = ?',
      whereArgs: [p.id, idAdmin],
    );
  }

  Future<void> hapusProduk(int idProduk, int idAdmin) async {
    final db = await database;
    await db.delete('produk',
        where: 'id_produk = ? AND id_admin = ?',
        whereArgs: [idProduk, idAdmin]);
  }

  /// Menambah stok (barang masuk / restock) sebanyak [jumlah].
  Future<void> tambahStok(int idProduk, int jumlah, int idAdmin) async {
    final db = await database;
    await db.rawUpdate(
      'UPDATE produk SET stok = stok + ? WHERE id_produk = ? AND id_admin = ?',
      [jumlah, idProduk, idAdmin],
    );
  }

  /// Kasir: menjual beberapa produk sekaligus. [keranjang] berisi
  /// id produk -> jumlah. Semua stok dicek dulu; jika ada yang kurang,
  /// tidak ada yang diubah. Jika lolos, stok dikurangi dan setiap produk
  /// dicatat sebagai penjualan di Catatan Usaha, dalam satu transaksi database.
  /// Mengembalikan pesan error, atau null jika berhasil.
  Future<String?> jualBanyak(Map<int, int> keranjang, int idAdmin) async {
    if (keranjang.isEmpty) return 'Keranjang masih kosong.';
    final db = await database;
    return db.transaction<String?>((txn) async {
      final daftar = <(Produk, int)>[];
      for (final e in keranjang.entries) {
        if (e.value <= 0) continue;
        final rows = await txn.query('produk',
            where: 'id_produk = ? AND id_admin = ?',
            whereArgs: [e.key, idAdmin],
            limit: 1);
        if (rows.isEmpty) {
          return 'Ada produk yang sudah dihapus. Muat ulang halaman Kasir.';
        }
        final p = Produk.fromRow(rows.first);
        if (p.stok < e.value) {
          return 'Stok ${p.nama} hanya tersisa ${p.stok}.';
        }
        daftar.add((p, e.value));
      }
      if (daftar.isEmpty) return 'Keranjang masih kosong.';

      for (final (p, qty) in daftar) {
        await txn.update('produk', {'stok': p.stok - qty},
            where: 'id_produk = ? AND id_admin = ?',
            whereArgs: [p.id, idAdmin]);
        final t = TransaksiUsaha(
          jenis: JenisUsaha.penjualan,
          tanggal: DateTime.now(),
          item: p.nama,
          kategori: 'Produk',
          qty: qty.toDouble(),
          hargaSatuan: p.harga.toDouble(),
        );
        await txn.insert('usaha_transaksi', _usahaKeMap(t, idAdmin));
      }
      return null;
    });
  }

  // ===================== TRANSAKSI =====================

  Map<String, Object?> _toMap(Transaksi t, int idAdmin) => {
        'tanggal': tanggalDb(t.tanggal),
        'deskripsi': t.deskripsi,
        'jumlah': t.jumlah,
        t.kolomKategori: t.kategori,
        'id_admin': idAdmin,
      };

  Future<int> tambahTransaksi(Transaksi t, int idAdmin) async {
    final db = await database;
    return db.insert(t.tabel, _toMap(t, idAdmin));
  }

  Future<void> ubahTransaksi(Transaksi t, int idAdmin) async {
    final db = await database;
    await db.update(t.tabel, _toMap(t, idAdmin),
        where: '${t.kolomId} = ? AND id_admin = ?', whereArgs: [t.id, idAdmin]);
  }

  Future<void> hapusTransaksi(Transaksi t, int idAdmin) async {
    final db = await database;
    await db.delete(t.tabel,
        where: '${t.kolomId} = ? AND id_admin = ?', whereArgs: [t.id, idAdmin]);
  }

  /// Daftar transaksi gabungan, terbaru dulu.
  /// [bulan] format "yyyy-MM" untuk filter per bulan (opsional).
  Future<List<Transaksi>> daftarTransaksi(int idAdmin,
      {String? bulan, int? limit}) async {
    final db = await database;
    final filter = bulan == null ? '' : ' AND substr(tanggal, 1, 7) = ?';
    final args = <Object?>[
      idAdmin,
      if (bulan != null) bulan,
      idAdmin,
      if (bulan != null) bulan,
    ];
    final rows = await db.rawQuery('''
      SELECT id_pemasukan AS id, 'pemasukan' AS jenis, tanggal, deskripsi,
             jumlah, sumber AS kategori
        FROM pemasukan WHERE id_admin = ?$filter
      UNION ALL
      SELECT id_pengeluaran AS id, 'pengeluaran' AS jenis, tanggal, deskripsi,
             jumlah, kategori
        FROM pengeluaran WHERE id_admin = ?$filter
      ORDER BY tanggal DESC, id DESC
      ${limit != null ? 'LIMIT $limit' : ''}
    ''', args);
    return rows.map(Transaksi.fromRow).toList();
  }

  /// Total jumlah dari satu tabel; opsional difilter per bulan "yyyy-MM".
  Future<double> total(String tabel, int idAdmin, {String? bulan}) async {
    final db = await database;
    final rows = await db.rawQuery(
      'SELECT COALESCE(SUM(jumlah), 0) AS total FROM $tabel WHERE id_admin = ?'
      '${bulan != null ? ' AND substr(tanggal, 1, 7) = ?' : ''}',
      [idAdmin, if (bulan != null) bulan],
    );
    return (rows.first['total'] as num).toDouble();
  }

  /// Pengeluaran per kategori dalam satu bulan.
  Future<Map<String, double>> distribusiPengeluaran(
      int idAdmin, String bulan) async {
    final db = await database;
    final rows = await db.rawQuery('''
      SELECT kategori, SUM(jumlah) AS total FROM pengeluaran
       WHERE id_admin = ? AND substr(tanggal, 1, 7) = ?
       GROUP BY kategori ORDER BY total DESC
    ''', [idAdmin, bulan]);
    return {
      for (final r in rows)
        r['kategori'] as String: (r['total'] as num).toDouble(),
    };
  }

  /// Saldo kumulatif di akhir tiap bulan untuk [jumlahBulan] bulan terakhir.
  /// Menggantikan data dummy grafik di dashboard web lama.
  Future<List<MapEntry<DateTime, double>>> trenSaldo(int idAdmin,
      {int jumlahBulan = 6}) async {
    final db = await database;
    Future<Map<String, double>> perBulan(String tabel) async {
      final rows = await db.rawQuery('''
        SELECT substr(tanggal, 1, 7) AS bln, SUM(jumlah) AS total
          FROM $tabel WHERE id_admin = ? GROUP BY bln
      ''', [idAdmin]);
      return {
        for (final r in rows) r['bln'] as String: (r['total'] as num).toDouble()
      };
    }

    final masuk = await perBulan('pemasukan');
    final keluar = await perBulan('pengeluaran');

    final now = DateTime.now();
    final hasil = <MapEntry<DateTime, double>>[];
    for (var i = jumlahBulan - 1; i >= 0; i--) {
      final bulan = DateTime(now.year, now.month - i, 1);
      final key = kunciBulan(bulan);
      double saldo = 0;
      masuk.forEach((k, v) {
        if (k.compareTo(key) <= 0) saldo += v;
      });
      keluar.forEach((k, v) {
        if (k.compareTo(key) <= 0) saldo -= v;
      });
      hasil.add(MapEntry(bulan, saldo));
    }
    return hasil;
  }
}
