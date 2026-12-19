import 'package:flutter/material.dart';

/// Kartu disusun 1 kolom di layar sempit, 2 kolom di layar lebar.
/// Tinggi tiap baris mengikuti kartu tertinggi.
class AdaptiveGrid extends StatelessWidget {
  const AdaptiveGrid({
    super.key,
    required this.children,
    this.minColumnWidth = 520,
    this.spacing = 12,
  });
  final List<Widget> children;
  final double minColumnWidth;
  final double spacing;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, c) {
      final cols = (c.maxWidth / minColumnWidth).floor().clamp(1, 3);
      if (cols == 1) {
        return Column(children: [
          for (final w in children)
            Padding(padding: EdgeInsets.only(bottom: spacing), child: w),
        ]);
      }
      final rows = <Widget>[];
      for (var i = 0; i < children.length; i += cols) {
        final slice = children.skip(i).take(cols).toList();
        rows.add(Padding(
          padding: EdgeInsets.only(bottom: spacing),
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var j = 0; j < cols; j++) ...[
                  if (j > 0) SizedBox(width: spacing),
                  Expanded(
                      child: j < slice.length ? slice[j] : const SizedBox()),
                ],
              ],
            ),
          ),
        ));
      }
      return Column(children: rows);
    });
  }
}