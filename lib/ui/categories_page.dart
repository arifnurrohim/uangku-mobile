import 'package:flutter/material.dart' hide Text;
import '../core/app_text.dart';
import '../core/i18n.dart';
import 'package:provider/provider.dart';

import '../models.dart';
import '../state/app_state.dart';
import 'widgets.dart';

const _categoryIcons = [
  'restaurant',
  'directions_car',
  'receipt_long',
  'shopping_bag',
  'home',
  'school',
  'health_and_safety',
  'sports_esports',
  'flight',
  'pets',
  'savings',
  'work',
  'coffee',
  'fitness',
  'phone',
  'wifi',
  'gift',
  'child',
  'brush',
  'movie',
  'local_gas_station',
  'medical',
  'water_drop',
  'electric_bolt',
];

const _categoryEmojis = [
  '🍚', '🍜', '🍔', '🍕', '🍟', '🍱', '🥗', '🍎', '🥦', '☕️', '🥤', '🍰',
  '🛒', '🛍️', '👕', '👟', '👜', '🎁',
  '⛽️', '🚗', '🏍️', '🚌', '🚕', '🅿️', '🎫', '🚲️',
  '💡', '💧', '🔥', '📱', '🌐', '🔋',
  '🏠', '🛋️', '🧹', '🧰',
  '🏥', '💊', '🩺', '🦷', '🧼',
  '🏋️', '🚴', '🧘',
  '🎓️', '📚️', '✏️', '🎒', '🏫',
  '🎬', '🎮️', '🎵', '🎟️',
  '✈️', '🏨', '🧳', '🏖️', '⛺️',
  '👶', '🧸', '🐶', '🐱',
  '🏦', '💳️', '💰️', '🪙', '🧾', '📈', '💼', '💻️',
  '🤝', '❤️', '🎉', '🛡️',
];

const _categoryColors = ['primary', 'secondary', 'success', 'warning'];

class CategoriesPage extends StatelessWidget {
  const CategoriesPage({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    return Scaffold(
      appBar: AppBar(title: const Text('Kategori')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openEditor(context),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Kategori'),
      ),
      body: FutureBuilder<List<CategoryRecord>>(
        future: state.categories(),
        builder: (context, snapshot) {
          final categories = snapshot.data ?? const <CategoryRecord>[];
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (categories.isEmpty) {
            return const EmptyState(
              icon: Icons.category_outlined,
              title: 'Belum ada kategori',
              message: 'Tambahkan kategori untuk mengelompokkan pengeluaran.',
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 100),
            itemCount: categories.length,
            separatorBuilder: (_, _) => const SizedBox(height: 8),
            itemBuilder: (context, index) {
              final category = categories[index];
              return SurfaceCard(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                child: Row(
                  children: [
                    CategoryAvatar(category: category, size: 44),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            category.name,
                            style: Theme.of(context)
                                .textTheme
                                .bodyLarge
                                ?.copyWith(fontWeight: FontWeight.w700),
                          ),
                          Text(
                            colorTokenLabel(category.color),
                            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                                ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: () => _openEditor(context, existing: category),
                      icon: const Icon(Icons.edit_outlined),
                      tooltip: tr('Edit'),
                    ),
                    IconButton(
                      onPressed: () => _delete(context, category),
                      icon: const Icon(Icons.delete_outline_rounded),
                      tooltip: tr('Hapus'),
                    ),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }

  Future<void> _openEditor(BuildContext context, {CategoryRecord? existing}) async {
    final result = await showDialog<CategoryDraft>(
      context: context,
      builder: (context) => _CategoryEditor(existing: existing),
    );
    if (result == null || !context.mounted) return;
    final state = context.read<AppState>();
    try {
      if (existing == null) {
        await state.addCategory(
          name: result.name,
          icon: result.icon,
          color: result.color,
        );
      } else {
        await state.updateCategory(
          existing,
          name: result.name,
          icon: result.icon,
          color: result.color,
        );
      }
    } catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$error')));
      }
    }
  }

  Future<void> _delete(BuildContext context, CategoryRecord category) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Hapus ${category.name}?'),
        content: const Text(
          'Transaksi dengan kategori ini akan menjadi "Tanpa kategori". Anggaran kategori juga ikut terhapus.',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Batal')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Hapus')),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    try {
      await context.read<AppState>().deleteCategory(category);
    } catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$error')));
      }
    }
  }
}

class CategoryDraft {
  final String name;
  final String icon;
  final String color;

  const CategoryDraft(this.name, this.icon, this.color);
}

class _CategoryEditor extends StatefulWidget {
  final CategoryRecord? existing;

  const _CategoryEditor({this.existing});

  @override
  State<_CategoryEditor> createState() => _CategoryEditorState();
}

class _CategoryEditorState extends State<_CategoryEditor> {
  late final TextEditingController _name;
  late String _icon;
  late String _color;
  final _formKey = GlobalKey<FormState>();

  @override
  void initState() {
    super.initState();
    _name = TextEditingController(text: widget.existing?.name ?? '');
    _icon = widget.existing?.icon ?? _categoryIcons.first;
    _color = widget.existing?.color ?? 'primary';
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Widget _iconTile(BuildContext context, String icon) {
    final selected = _icon == icon;
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: () => setState(() => _icon = icon),
      child: Container(
        width: 44,
        height: 44,
        decoration: BoxDecoration(
          color: selected
              ? Theme.of(context).colorScheme.primary.withValues(alpha: 0.14)
              : null,
          borderRadius: BorderRadius.circular(12),
        ),
        child: isEmojiIcon(icon)
            ? Center(
                child: Text(icon, style: const TextStyle(fontSize: 22)),
              )
            : Icon(
                iconForName(icon),
                color: selected
                    ? Theme.of(context).colorScheme.primary
                    : Theme.of(context).colorScheme.onSurfaceVariant,
              ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.existing == null ? 'Kategori baru' : 'Edit kategori'),
      content: SizedBox(
        width: 420,
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextFormField(
                  controller: _name,
                  autofocus: true,
                  maxLength: 40,
                  decoration: InputDecoration(labelText: tr('Nama kategori')),
                  validator: (value) {
                    if ((value ?? '').trim().isEmpty) return tr('Nama wajib diisi.');
                    return null;
                  },
                ),
                const SizedBox(height: 10),
                Text('Ikon', style: Theme.of(context).textTheme.labelLarge),
                const SizedBox(height: 6),
                SizedBox(
                  height: 260,
                  child: SingleChildScrollView(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          tr('Ikon dasar'),
                          style: Theme.of(context).textTheme.labelSmall,
                        ),
                        const SizedBox(height: 6),
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: [
                            for (final icon in [
                              if (!isEmojiIcon(_icon)) _icon,
                              ..._categoryIcons.where((item) => item != _icon),
                            ])
                              _iconTile(context, icon),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Text(
                          tr('Emoji kategori'),
                          style: Theme.of(context).textTheme.labelSmall,
                        ),
                        const SizedBox(height: 6),
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: [
                            for (final icon in [
                              if (isEmojiIcon(_icon)) _icon,
                              ..._categoryEmojis.where((item) => item != _icon),
                            ])
                              _iconTile(context, icon),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Text('Warna', style: Theme.of(context).textTheme.labelLarge),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  children: [
                    for (final color in _categoryColors)
                      ChoiceChip(
                        label: Text(colorTokenLabel(color)),
                        selected: _color == color,
                        onSelected: (_) => setState(() => _color = color),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Batal')),
        FilledButton(
          onPressed: () {
            if (!_formKey.currentState!.validate()) return;
            Navigator.pop(
              context,
              CategoryDraft(_name.text.trim(), _icon, _color),
            );
          },
          child: const Text('Simpan'),
        ),
      ],
    );
  }
}
