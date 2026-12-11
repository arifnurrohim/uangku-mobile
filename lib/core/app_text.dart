import 'package:flutter/material.dart' as material;

import 'i18n.dart';

class Text extends material.StatelessWidget {
  final String data;
  final material.TextStyle? style;
  final material.TextAlign? textAlign;
  final bool? softWrap;
  final material.TextOverflow? overflow;
  final int? maxLines;
  final material.TextScaler? textScaler;

  const Text(
    this.data, {
    super.key,
    this.style,
    this.textAlign,
    this.softWrap,
    this.overflow,
    this.maxLines,
    this.textScaler,
  });

  @override
  material.Widget build(material.BuildContext context) {
    return material.Text(
      tr(data),
      style: style,
      textAlign: textAlign,
      softWrap: softWrap,
      overflow: overflow,
      maxLines: maxLines,
      textScaler: textScaler,
    );
  }
}
