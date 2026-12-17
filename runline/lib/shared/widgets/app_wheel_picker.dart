import 'package:flutter/material.dart';

import '../../app/runline_tokens.dart';

/// iOS UIPickerView 스타일 휠. 시안의 WheelPicker (rows 5, itemH 36).
class AppWheelPicker<T> extends StatefulWidget {
  const AppWheelPicker({
    super.key,
    required this.items,
    required this.value,
    required this.onChanged,
    required this.labelOf,
    required this.semanticLabel,
    this.rows = 5,
    this.itemExtent = 36,
  });

  final List<T> items;
  final T value;
  final ValueChanged<T> onChanged;
  final String Function(T item) labelOf;
  final String semanticLabel;
  final int rows;
  final double itemExtent;

  @override
  State<AppWheelPicker<T>> createState() => _AppWheelPickerState<T>();
}

class _AppWheelPickerState<T> extends State<AppWheelPicker<T>> {
  late final FixedExtentScrollController _controller =
      FixedExtentScrollController(initialItem: _indexOf(widget.value));

  int _indexOf(T value) =>
      widget.items.indexOf(value).clamp(0, widget.items.length - 1);

  @override
  void didUpdateWidget(covariant AppWheelPicker<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    final index = _indexOf(widget.value);
    if (_controller.hasClients && _controller.selectedItem != index) {
      _controller.jumpToItem(index);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final selected = _indexOf(widget.value);
    return Semantics(
      label: widget.semanticLabel,
      value: widget.labelOf(widget.value),
      child: SizedBox(
        height: widget.rows * widget.itemExtent,
        child: Stack(
          children: [
            // 선택 줄 강조
            Center(
              child: Container(
                height: widget.itemExtent,
                margin: const EdgeInsets.symmetric(horizontal: 4),
                decoration: BoxDecoration(
                  color: t.fill,
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
            ShaderMask(
              shaderCallback: (rect) => const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Colors.transparent,
                  Colors.black,
                  Colors.black,
                  Colors.transparent,
                ],
                stops: [0, .32, .68, 1],
              ).createShader(rect),
              blendMode: BlendMode.dstIn,
              child: ListWheelScrollView.useDelegate(
                controller: _controller,
                itemExtent: widget.itemExtent,
                diameterRatio: 3,
                perspective: .001,
                physics: const FixedExtentScrollPhysics(),
                // 부모 값에 맞춰 이동(jumpToItem)할 때는 다시 알리지 않음
                onSelectedItemChanged: (index) {
                  if (widget.items[index] != widget.value) {
                    widget.onChanged(widget.items[index]);
                  }
                },
                childDelegate: ListWheelChildBuilderDelegate(
                  childCount: widget.items.length,
                  builder: (context, index) {
                    final distance = (index - selected).abs();
                    return GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () => _controller.animateToItem(
                        index,
                        duration: const Duration(milliseconds: 200),
                        curve: Curves.easeOut,
                      ),
                      child: Center(
                        child: Text(
                          widget.labelOf(widget.items[index]),
                          style: TextStyle(
                            fontSize: distance == 0 ? 22 : 19,
                            fontWeight: distance == 0
                                ? FontWeight.w600
                                : FontWeight.w400,
                            color: distance == 0 ? t.label : t.secondary,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
