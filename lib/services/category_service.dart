import '../models/category_model.dart';
import '../models/transaction_model.dart';
import '../repositories/category_repository.dart';
import 'auth_service.dart';

class CategoryService {
  CategoryService({CategoryRepository? repo, AuthService? auth})
    : _repo = repo ?? CategoryRepository(),
      _auth = auth ?? AuthService();

  final CategoryRepository _repo;
  final AuthService _auth;

  // (slug, nama, tipe, default_nature)
  static const _defaults =
      <(String, String, TransactionType, TransactionNature?)>[
        ('in_gaji', 'Gaji', TransactionType.income, null),
        ('in_freelance', 'Jasa/Freelance', TransactionType.income, null),
        ('in_bonus', 'Bonus', TransactionType.income, null),
        ('in_hadiah', 'Hadiah', TransactionType.income, null),
        ('in_lainnya', 'Lainnya', TransactionType.income, null),
        (
          'ex_makanan',
          'Makanan',
          TransactionType.expense,
          TransactionNature.need,
        ),
        (
          'ex_transport',
          'Transportasi',
          TransactionType.expense,
          TransactionNature.need,
        ),
        (
          'ex_pendidikan',
          'Pendidikan',
          TransactionType.expense,
          TransactionNature.need,
        ),
        (
          'ex_belanja',
          'Belanja',
          TransactionType.expense,
          TransactionNature.want,
        ),
        (
          'ex_tagihan',
          'Tagihan',
          TransactionType.expense,
          TransactionNature.need,
        ),
        (
          'ex_lainnya',
          'Lainnya',
          TransactionType.expense,
          TransactionNature.want,
        ),
      ];

  Stream<List<CategoryModel>> watchCategories() =>
      _repo.watchCategories(_auth.uid);

  /// Membuat kategori bawaan sekali saja untuk user baru.
  /// ID dokumen deterministik (`{uid}_{slug}`), jadi aman bila terpanggil ulang.
  Future<void> ensureDefaultCategories() async {
    final uid = _auth.uid;
    if (await _repo.hasAny(uid)) return;

    final now = DateTime.now();
    await _repo.createMany([
      for (final d in _defaults)
        CategoryModel(
          id: '${uid}_${d.$1}',
          userId: uid,
          name: d.$2,
          type: d.$3,
          defaultNature: d.$4,
          createdAt: now,
        ),
    ]);
  }
}
