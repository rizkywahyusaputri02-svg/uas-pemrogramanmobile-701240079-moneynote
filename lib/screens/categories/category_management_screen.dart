import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../models/category.dart';
import '../../providers/auth_provider.dart';
import '../../providers/category_provider.dart';

class CategoryManagementScreen extends StatefulWidget {
  const CategoryManagementScreen({super.key});

  @override
  State<CategoryManagementScreen> createState() =>
      _CategoryManagementScreenState();
}

class _CategoryManagementScreenState
    extends State<CategoryManagementScreen> {
  static const Color blue = Color(0xFF3979F6);
  static const Color darkBlue = Color(0xFF17264A);
  static const Color background = Color(0xFFF3F6FF);

  String selectedType = 'expense';
  bool _loaded = false;

  final List<String> _icons = [
    '🍔', '🛒', '🚗', '🏠', '💊', '🎮',
    '👕', '📚', '☕', '💰', '💼', '🎁',
    '🐱', '✈️', '💡', '📱', '🎓', '🏥',
  ];

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();

    if (!_loaded) {
      _loaded = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _loadCategories();
      });
    }
  }

  Future<void> _loadCategories() async {
    final userId = context.read<AuthProvider>().userId;
    if (userId == null || userId.isEmpty) return;

    await context.read<CategoryProvider>().loadCategories(userId);
  }

  Future<void> _showCategoryDialog({Category? category}) async {
    final userId = context.read<AuthProvider>().userId;
    if (userId == null) return;

    final nameController = TextEditingController(
      text: category?.name ?? '',
    );

    String type = category?.type ?? selectedType;
    String icon = category?.icon ?? '🍔';
    bool saving = false;

    await showDialog(
      context: context,
      builder: (dialogContext) {
        final messenger = ScaffoldMessenger.of(dialogContext);
        final navigator = Navigator.of(dialogContext);

        return StatefulBuilder(
          builder: (dialogBuilderContext, setDialogState) {
            return AlertDialog(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(22),
              ),
              title: Text(
                category == null ? 'Tambah Kategori' : 'Edit Kategori',
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  color: darkBlue,
                ),
              ),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Nama kategori'),
                    const SizedBox(height: 8),
                    TextField(
                      controller: nameController,
                      autofocus: true,
                      decoration: InputDecoration(
                        hintText: 'Contoh: Makanan',
                        filled: true,
                        fillColor: background,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(13),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                    const SizedBox(height: 18),
                    const Text('Jenis kategori'),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: _typeChoice(
                            label: 'Pengeluaran',
                            value: 'expense',
                            current: type,
                            onTap: () {
                              setDialogState(() => type = 'expense');
                            },
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _typeChoice(
                            label: 'Pemasukan',
                            value: 'income',
                            current: type,
                            onTap: () {
                              setDialogState(() => type = 'income');
                            },
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    const Text('Pilih ikon'),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 9,
                      runSpacing: 9,
                      children: _icons.map((item) {
                        final active = icon == item;

                        return InkWell(
                          borderRadius: BorderRadius.circular(12),
                          onTap: () {
                            setDialogState(() => icon = item);
                          },
                          child: Container(
                            width: 43,
                            height: 43,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: active
                                  ? const Color(0xFFDCE8FF)
                                  : background,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: active ? blue : Colors.transparent,
                                width: 1.5,
                              ),
                            ),
                            child: Text(
                              item,
                              style: const TextStyle(fontSize: 22),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: saving ? null : () => navigator.pop(),
                  child: const Text('Batal'),
                ),
                ElevatedButton(
                  onPressed: saving
                      ? null
                      : () async {
                          final name = nameController.text.trim();

                          if (name.isEmpty) {
                            messenger.showSnackBar(
                              const SnackBar(
                                content: Text(
                                  'Nama kategori tidak boleh kosong.',
                                ),
                              ),
                            );
                            return;
                          }

                          setDialogState(() => saving = true);

                          try {
                            final provider = dialogBuilderContext
                                .read<CategoryProvider>();

                            final newCategory = Category(
                              id: category?.id,
                              userId: userId,
                              name: name,
                              type: type,
                              icon: icon,
                              createdAt: category?.createdAt ??
                                  DateTime.now().toIso8601String(),
                            );

                            if (category == null) {
                              await provider.addCategory(newCategory);
                            } else {
                              await provider.updateCategory(newCategory);
                            }

                            if (!mounted || !dialogContext.mounted) return;

                            navigator.pop();

                            messenger.showSnackBar(
                              SnackBar(
                                content: Text(
                                  category == null
                                      ? 'Kategori berhasil ditambahkan.'
                                      : 'Kategori berhasil diperbarui.',
                                ),
                              ),
                            );
                          } catch (e) {
                            if (dialogContext.mounted) {
                              setDialogState(() => saving = false);
                            }

                            messenger.showSnackBar(
                              SnackBar(
                                content: Text(
                                  'Gagal menyimpan kategori: $e',
                                ),
                              ),
                            );
                          }
                        },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: blue,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: saving
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Text('Simpan'),
                ),
              ],
            );
          },
        );
      },
    );

    nameController.dispose();
  }

  Widget _typeChoice({
    required String label,
    required String value,
    required String current,
    required VoidCallback onTap,
  }) {
    final active = value == current;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: active ? const Color(0xFFE5EEFF) : background,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: active ? blue : Colors.transparent,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: active ? blue : darkBlue,
          ),
        ),
      ),
    );
  }

  Future<void> _deleteCategory(Category category) async {
    final userId = context.read<AuthProvider>().userId;
    if (userId == null || category.id == null) return;

    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          title: const Text('Hapus kategori?'),
          content: Text(
            'Kategori "${category.name}" akan dihapus dari daftar kategori aktif.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Batal'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text(
                'Hapus',
                style: TextStyle(color: Colors.red),
              ),
            ),
          ],
        );
      },
    );

    if (confirm != true || !mounted) return;

    try {
      await context.read<CategoryProvider>().deleteCategory(
        categoryId: category.id!,
        userId: userId,
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Kategori berhasil dihapus.'),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal menghapus kategori: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<CategoryProvider>();

    final categories = provider.categories
        .where(
          (item) => item.type == selectedType && !item.isDeleted,
        )
        .toList();

    return Container(
      color: background,
      child: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            // Pastikan halaman selalu memiliki lebar yang terbatas.
            final availableWidth = constraints.maxWidth.isFinite
                ? constraints.maxWidth
                : MediaQuery.sizeOf(context).width;

            final desktop = availableWidth >= 700;

            return SizedBox(
              width: availableWidth,
              child: SingleChildScrollView(
                padding: EdgeInsets.symmetric(
                  horizontal: desktop ? 36 : 20,
                  vertical: 25,
                ),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 850),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Kelola Kategori',
                          style: TextStyle(
                            fontSize: 26,
                            fontWeight: FontWeight.w800,
                            color: darkBlue,
                          ),
                        ),
                        const SizedBox(height: 7),
                        const Text(
                          'Atur kategori pemasukan dan pengeluaranmu.',
                          style: TextStyle(
                            color: Color(0xFF8995AE),
                            fontSize: 13,
                          ),
                        ),
                        const SizedBox(height: 25),
                        Container(
                          padding: const EdgeInsets.all(5),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: _tabButton(
                                  'Pengeluaran',
                                  'expense',
                                ),
                              ),
                              Expanded(
                                child: _tabButton(
                                  'Pemasukan',
                                  'income',
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 20),

                        // Judul dan tombol Tambah diberi batas ukuran.
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                selectedType == 'expense'
                                    ? 'Kategori Pengeluaran'
                                    : 'Kategori Pemasukan',
                                style: const TextStyle(
                                  fontSize: 17,
                                  fontWeight: FontWeight.w800,
                                  color: darkBlue,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            SizedBox(
                              width: 112,
                              height: 46,
                              child: ElevatedButton.icon(
                                onPressed: () => _showCategoryDialog(),
                                icon: const Icon(
                                  Icons.add_rounded,
                                  size: 19,
                                ),
                                label: const Text('Tambah'),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: blue,
                                  foregroundColor: Colors.white,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 10,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(13),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 15),

                        if (provider.isLoading)
                          const Center(
                            child: Padding(
                              padding: EdgeInsets.all(35),
                              child: CircularProgressIndicator(
                                color: blue,
                              ),
                            ),
                          )
                        else if (provider.errorMessage != null)
                          _errorView(provider.errorMessage!)
                        else if (categories.isEmpty)
                          _emptyView()
                        else
                          ...categories.map(_categoryTile),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _tabButton(String label, String value) {
    final active = selectedType == value;

    return InkWell(
      onTap: () => setState(() => selectedType = value),
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 13),
        decoration: BoxDecoration(
          color: active ? blue : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
        ),
        alignment: Alignment.center,
        child: Text(
          label,
          style: TextStyle(
            color: active ? Colors.white : darkBlue,
            fontWeight: FontWeight.w700,
            fontSize: 13,
          ),
        ),
      ),
    );
  }

  Widget _categoryTile(Category category) {
    return Container(
      margin: const EdgeInsets.only(bottom: 11),
      padding: const EdgeInsets.symmetric(
        horizontal: 15,
        vertical: 13,
      ),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(17),
      ),
      child: Row(
        children: [
          Container(
            width: 47,
            height: 47,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: const Color(0xFFEAF0FF),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Text(
              category.icon,
              style: const TextStyle(fontSize: 23),
            ),
          ),
          const SizedBox(width: 13),
          Expanded(
            child: Text(
              category.name,
              style: const TextStyle(
                color: darkBlue,
                fontWeight: FontWeight.w700,
                fontSize: 14,
              ),
            ),
          ),
          IconButton(
            tooltip: 'Edit kategori',
            onPressed: () => _showCategoryDialog(category: category),
            icon: const Icon(
              Icons.edit_outlined,
              color: blue,
              size: 21,
            ),
          ),
          IconButton(
            tooltip: 'Hapus kategori',
            onPressed: () => _deleteCategory(category),
            icon: const Icon(
              Icons.delete_outline_rounded,
              color: Colors.redAccent,
              size: 21,
            ),
          ),
        ],
      ),
    );
  }

  Widget _emptyView() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(30),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
      ),
      child: const Column(
        children: [
          Icon(
            Icons.category_outlined,
            size: 43,
            color: Color(0xFF9AA8C2),
          ),
          SizedBox(height: 12),
          Text(
            'Belum ada kategori',
            style: TextStyle(
              color: darkBlue,
              fontWeight: FontWeight.w800,
            ),
          ),
          SizedBox(height: 5),
          Text(
            'Tekan tombol Tambah untuk membuat kategori.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Color(0xFF8995AE),
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }

  Widget _errorView(String message) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          const Icon(
            Icons.error_outline_rounded,
            color: Colors.red,
            size: 35,
          ),
          const SizedBox(height: 10),
          Text(message, textAlign: TextAlign.center),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: _loadCategories,
            icon: const Icon(Icons.refresh_rounded),
            label: const Text('Coba lagi'),
          ),
        ],
      ),
    );
  }
}
