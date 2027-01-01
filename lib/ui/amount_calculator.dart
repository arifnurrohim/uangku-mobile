import 'package:flutter/material.dart' hide Text;

import '../core/app_text.dart';
import '../core/i18n.dart';

Future<void> openAmountCalculator(
  BuildContext context,
  TextEditingController controller,
) async {
  final initial =
      int.tryParse(controller.text.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0;
  final result = await showDialog<int>(
    context: context,
    builder: (_) => _AmountCalculatorDialog(initial: initial),
  );
  if (result == null || !context.mounted) return;
  controller.text = result.toString();
  controller.selection = TextSelection.collapsed(offset: controller.text.length);
}

Widget amountCalculatorButton(
  BuildContext context,
  TextEditingController controller,
) {
  return IconButton(
    tooltip: tr('Buka kalkulator'),
    onPressed: () => openAmountCalculator(context, controller),
    icon: const Icon(Icons.calculate_outlined),
  );
}

class _AmountCalculatorDialog extends StatefulWidget {
  final int initial;

  const _AmountCalculatorDialog({required this.initial});

  @override
  State<_AmountCalculatorDialog> createState() => _AmountCalculatorDialogState();
}

class _AmountCalculatorDialogState extends State<_AmountCalculatorDialog> {
  late String _entry;
  double? _accumulator;
  String? _operator;
  bool _waiting = false;
  String _error = '';

  @override
  void initState() {
    super.initState();
    _entry = widget.initial > 0 ? widget.initial.toString() : '';
  }

  double _entryNumber() => double.tryParse(_entry) ?? 0;

  String _cleanNumber(double value) {
    final rounded = (value * 1000000).round() / 1000000;
    if (rounded == rounded.roundToDouble()) return rounded.toInt().toString();
    return rounded.toString();
  }

  String _formatNumber(String text) {
    if (text.isEmpty) return '0';
    final negative = text.startsWith('-');
    final unsigned = negative ? text.substring(1) : text;
    final parts = unsigned.split('.');
    final whole = parts.first.isEmpty ? '0' : parts.first;
    final grouped = whole.replaceAllMapped(
      RegExp(r'\B(?=(\d{3})+(?!\d))'),
      (_) => '.',
    );
    final decimal = parts.length > 1 ? ',${parts[1]}' : '';
    return '${negative ? '-' : ''}$grouped$decimal';
  }

  double? _calculate(double a, double b, String op) {
    if (op == '+') return a + b;
    if (op == '-') return a - b;
    if (op == '*') return a * b;
    if (op == '/' && b == 0) return null;
    if (op == '/') return a / b;
    return b;
  }

  void _appendDigit(String digit) {
    setState(() {
      _error = '';
      if (_waiting) {
        _entry = digit;
        _waiting = false;
      } else {
        if (_entry.replaceAll(RegExp(r'\D'), '').length >= 15) return;
        _entry = _entry == '0' ? digit : '$_entry$digit';
      }
    });
  }

  void _appendDecimal() {
    setState(() {
      _error = '';
      if (_waiting) {
        _entry = '0.';
        _waiting = false;
      } else if (!_entry.contains('.')) {
        _entry = '${_entry.isEmpty ? '0' : _entry}.';
      }
    });
  }

  void _negate() {
    setState(() {
      _error = '';
      if (_entry.isEmpty || _entry == '0') {
        _entry = '0';
      } else if (_entry.startsWith('-')) {
        _entry = _entry.substring(1);
      } else {
        _entry = '-$_entry';
      }
      _waiting = false;
    });
  }

  void _chooseOperator(String nextOperator) {
    setState(() {
      _error = '';
      final value = _entryNumber();
      if (_accumulator == null) {
        _accumulator = value;
      } else if (_operator != null && !_waiting) {
        final result = _calculate(_accumulator!, value, _operator!);
        if (result == null) {
          _error = tr('Tidak bisa membagi dengan 0.');
          return;
        }
        _accumulator = result;
        _entry = _cleanNumber(result);
      }
      _operator = nextOperator;
      _waiting = true;
    });
  }

  void _equals() {
    setState(() {
      _error = '';
      if (_operator == null || _accumulator == null) {
        _entry = _cleanNumber(_entryNumber());
        _waiting = true;
        return;
      }
      final result = _calculate(
        _accumulator!,
        _waiting ? _accumulator! : _entryNumber(),
        _operator!,
      );
      if (result == null) {
        _error = tr('Tidak bisa membagi dengan 0.');
        return;
      }
      _entry = _cleanNumber(result);
      _accumulator = null;
      _operator = null;
      _waiting = true;
    });
  }

  void _reset() {
    setState(() {
      _entry = '';
      _accumulator = null;
      _operator = null;
      _waiting = false;
      _error = '';
    });
  }

  void _apply() {
    double? result;
    if (_operator != null && _accumulator != null) {
      result = _calculate(
        _accumulator!,
        _waiting ? _accumulator! : _entryNumber(),
        _operator!,
      );
    } else {
      result = _entryNumber();
    }
    if (result == null) {
      setState(() => _error = tr('Tidak bisa membagi dengan 0.'));
      return;
    }
    final rounded = result.round();
    if (!rounded.isFinite || rounded <= 0) {
      setState(() => _error = tr('Nominal pada kalkulator harus lebih dari 0.'));
      return;
    }
    Navigator.of(context).pop(rounded);
  }

  @override
  Widget build(BuildContext context) {
    final symbols = {'+': '+', '-': '−', '*': '×', '/': '÷'};
    final expression = _operator != null && _accumulator != null
        ? '${_formatNumber(_cleanNumber(_accumulator!))} ${symbols[_operator]}'
        : '';
    return AlertDialog(
      title: const Text('Kalkulator'),
      content: SizedBox(
        width: 340,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.surfaceContainerLow,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      expression.isEmpty ? ' ' : expression,
                      style: Theme.of(context).textTheme.bodySmall,
                      maxLines: 1,
                    ),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerRight,
                      child: Text(
                        _formatNumber(_entry),
                        style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                        maxLines: 1,
                      ),
                    ),
                    if (_error.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Text(
                          _error,
                          style: TextStyle(
                            color: Theme.of(context).colorScheme.error,
                            fontSize: 12,
                          ),
                          textAlign: TextAlign.end,
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              GridView.count(
                crossAxisCount: 4,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                mainAxisSpacing: 8,
                crossAxisSpacing: 8,
                childAspectRatio: 1.45,
                children: [
                  _button('7', () => _appendDigit('7')),
                  _button('8', () => _appendDigit('8')),
                  _button('9', () => _appendDigit('9')),
                  _button('÷', () => _chooseOperator('/'), operator: true),
                  _button('4', () => _appendDigit('4')),
                  _button('5', () => _appendDigit('5')),
                  _button('6', () => _appendDigit('6')),
                  _button('×', () => _chooseOperator('*'), operator: true),
                  _button('1', () => _appendDigit('1')),
                  _button('2', () => _appendDigit('2')),
                  _button('3', () => _appendDigit('3')),
                  _button('−', () => _chooseOperator('-'), operator: true),
                  _button('.', _appendDecimal),
                  _button('0', () => _appendDigit('0')),
                  _button('±', _negate),
                  _button('+', () => _chooseOperator('+'), operator: true),
                  const SizedBox.shrink(),
                  const SizedBox.shrink(),
                  const SizedBox.shrink(),
                  _button('=', _equals, filled: true),
                ],
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _reset,
          child: const Text('CLEAR'),
        ),
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('CANCEL'),
        ),
        FilledButton(
          onPressed: _apply,
          child: const Text('OK'),
        ),
      ],
    );
  }

  Widget _button(
    String label,
    VoidCallback onPressed, {
    bool operator = false,
    bool filled = false,
  }) {
    final style = ButtonStyle(
      padding: const WidgetStatePropertyAll(EdgeInsets.zero),
      textStyle: const WidgetStatePropertyAll(
        TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
      ),
    );
    if (filled) {
      return FilledButton(onPressed: onPressed, style: style, child: Text(label));
    }
    if (operator) {
      return FilledButton.tonal(
        onPressed: onPressed,
        style: style,
        child: Text(label),
      );
    }
    return OutlinedButton(onPressed: onPressed, style: style, child: Text(label));
  }
}
