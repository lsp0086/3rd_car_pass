import 'package:flutter/material.dart';

import '../models/light_state.dart';

/// 底部选项区：一排紧凑按钮展示全部灯光操作，屏幕窄时可左右滑动。
class OptionSelector extends StatelessWidget {
  final LightOption? selected;
  final void Function(LightOption option) onSelected;

  const OptionSelector({
    super.key,
    required this.selected,
    required this.onSelected,
  });

  static const _buttonWidth = 108.0;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: ConstrainedBox(
          constraints: BoxConstraints(minWidth: constraints.maxWidth),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final option in LightOption.values)
                SizedBox(
                  width: _buttonWidth,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: _OptionButton(
                      option: option,
                      selected: selected == option,
                      onTap: () => onSelected(option),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _OptionButton extends StatelessWidget {
  final LightOption option;
  final bool selected;
  final VoidCallback onTap;

  const _OptionButton({
    required this.option,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 5),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          gradient: selected
              ? const LinearGradient(
                  colors: [Color(0x2AFFC24B), Color(0x14FFC24B)],
                )
              : const LinearGradient(
                  colors: [Color(0xFF18202B), Color(0xFF121821)],
                ),
          border: Border.all(
            color: selected ? const Color(0xFFFFC24B) : const Color(0x1FFFFFFF),
            width: selected ? 1.8 : 1,
          ),
          boxShadow: selected
              ? [
                  BoxShadow(
                    color: const Color(0x59FFC24B),
                    blurRadius: 16,
                    offset: const Offset(0, 2),
                  ),
                ]
              : null,
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              option.icon,
              size: 20,
              color: selected
                  ? const Color(0xFFFFC24B)
                  : const Color(0xFFB9C4D0),
            ),
            const SizedBox(height: 4),
            Flexible(
              child: Text(
                option.label,
                textAlign: TextAlign.center,
                maxLines: 3,
                style: TextStyle(
                  fontSize: 11,
                  height: 1.15,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  color: selected
                      ? const Color(0xFFFFE9B3)
                      : const Color(0xFFE6EBF1),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
