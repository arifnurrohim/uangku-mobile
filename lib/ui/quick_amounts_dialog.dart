import 'package:flutter/material.dart' hide Text;
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../core/app_text.dart';
import '../core/format.dart';
import '../core/i18n.dart';
import '../core/quick_amounts.dart';
import '../state/app_state.dart';
import 'amount_calculator.dart';

Future<void> showQuickAmountManager(BuildContext context) {
  return showDialog<void>(
    context: context,
    builder: (_) => const _QuickAmountsDialog(),
  );
}

class _QuickAmountsDialog extends StatefulWidget {
  const _QuickAmountsDialog();

  @override
  State<_QuickAmountsDialog> createState() => _QuickAmountsDialogState();
}

class _QuickAmountsDialogState extends State<_QuickAmountsDialog> {
  late List<int> _amounts;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _amounts = List<int>.from(context.read<AppState>().quickAmounts);
  }

  Future<void> _add() async {
    final amount = await _askAmount();
    if (amount == null) return;
    await _save([..._amounts, amount]);
  }

  Future<void> _edit(int index) async {
    final amount = await _askAmount(current: _amounts[index], index: index);
    if (amount == null) return;
    final next = List<int>.from(_amounts)..[index] = amount;
    await _save(next);
  }

  Future<void> _delete(int index) async {
    final amount = _amounts[index];
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Hapus nominal cepat'),
        content: Text('Hapus nominal cepat ${rupiah(amount)}?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Tidak'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Ya'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    await _save([..._amounts]..removeAt(index));
  }

  Future<void> _save(List<int> next) async {
    setState(() => _busy = true);
    try {
      await context.read<AppState>().setQuickAmounts(next);
      if (!mounted) return;
      setState(() => _amounts = List<int>.from(next));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<int?> _askAmount({int? current, int? index}) {
    return showDialog<int>(
      context: context,
      builder: (_) => _QuickAmountEditorDialog(
        current: current,
        existing: [
          for (var i = 0; i < _amounts.length; i++)
            if (i != index) _amounts[i],
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final canAdd = _amounts.length < maxQuickAmounts && !_busy;
    return AlertDialog(
      title: const Text('Kelola nominal cepat'),
      content: SizedBox(
        width: 380,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              tr('{count} nominal cepat').replaceFirst(
                '{count}',
                _amounts.length.toString(),
              ),
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 8),
            if (_amounts.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 20),
                child: Text(
                  'Belum ada nominal cepat. Tambahkan nominal pertamamu.',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                ),
              )
            else
              ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 300),
                child: ListView.separated(
                  shrinkWrap: true,
                  itemCount: _amounts.length,
                  separatorBuilder: (_, _) => const Divider(height: 1),
                  itemBuilder: (context, index) {
                    final amount = _amounts[index];
                    return ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.payments_outlined),
                      title: Text(
                        rupiah(amount),
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            tooltip: tr('Edit nominal cepat'),
                            onPressed: _busy ? null : () => _edit(index),
                            icon: const Icon(Icons.edit_outlined),
                          ),
                          IconButton(
                            tooltip: tr('Hapus nominal cepat'),
                            onPressed: _busy ? null : () => _delete(index),
                            icon: const Icon(Icons.delete_outline_rounded),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
            const SizedBox(height: 10),
            Text(
              'Nominal cepat akan tampil sebagai tombol di formulir transaksi. '
              'Maksimal $maxQuickAmounts nominal.',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Tutup'),
        ),
        FilledButton.icon(
          onPressed: canAdd ? _add : null,
          icon: const Icon(Icons.add_rounded),
          label: const Text('Tambah'),
        ),
      ],
    );
  }
}

class _QuickAmountEditorDialog extends StatefulWidget {
  final int? current;
  final List<int> existing;

  const _QuickAmountEditorDialog({this.current, required this.existing});

  @override
  State<_QuickAmountEditorDialog> createState() => _QuickAmountEditorDialogState();
}

class _QuickAmountEditorDialogState extends State<_QuickAmountEditorDialog> {
  late final TextEditingController _controller;
  String _error = '';

  bool get _editing => widget.current != null;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(
      text: _editing ? widget.current.toString() : '',
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _save() {
    final amount = int.tryParse(_controller.text.replaceAll(RegExp(r'[^0-9]'), ''));
    if (amount == null || amount <= 0) {
      setState(() => _error = tr('Nominal cepat wajib lebih dari 0.'));
      return;
    }
    if (widget.existing.contains(amount)) {
      setState(() => _error = tr('Nominal cepat sudah ada.'));
      return;
    }
    Navigator.of(context).pop(amount);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(_editing ? 'Edit nominal cepat' : 'Tambah nominal cepat'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(
            controller: _controller,
            autofocus: true,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            decoration: InputDecoration(
              labelText: tr('Nominal (IDR)'),
              prefixText: 'Rp ',
              suffixIcon: amountCalculatorButton(context, _controller),
              errorText: _error.isEmpty ? null : _error,
            ),
            onSubmitted: (_) => _save(),
          ),
          const SizedBox(height: 8),
          Text(
            'Nominal cepat akan tampil sebagai tombol di formulir transaksi.',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Batal'),
        ),
        FilledButton(
          onPressed: _save,
          child: const Text('Simpan'),
        ),
      ],
    );
  }
}
