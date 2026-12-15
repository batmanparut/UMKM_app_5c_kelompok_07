/// Data satu usaha (UMKM) milik satu akun.
/// Disimpan di tabel `bisnis` (satu akun = satu usaha).
class Bisnis {
  final int id;
  final String nama;
  final String jenis;
  final String slogan;

  const Bisnis({
    required this.id,
    required this.nama,
    required this.jenis,
    this.slogan = '',
  });

  factory Bisnis.fromRow(Map<String, Object?> r) => Bisnis(
        id: r['id_bisnis'] as int,
        nama: r['nama'] as String,
        jenis: r['jenis'] as String,
        slogan: (r['slogan'] as String?) ?? '',
      );
}
