import 'package:caresync_staff/app/theme/app_colors.dart';
import 'package:caresync_staff/app/theme/app_spacing.dart';
import 'package:flutter/material.dart';

/// Warm ivory skeleton placeholders while clinical lists load.
class LoadingShimmerList extends StatefulWidget {
  const LoadingShimmerList({
    super.key,
    this.itemCount = 3,
    this.itemHeight = 92,
  });

  final int itemCount;
  final double itemHeight;

  @override
  State<LoadingShimmerList> createState() => _LoadingShimmerListState();
}

class _LoadingShimmerListState extends State<LoadingShimmerList>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final fill = Color.lerp(
          AppColors.mutedIvory,
          AppColors.sandSurface,
          _controller.value,
        )!;
        return Column(
          children: List<Widget>.generate(widget.itemCount, (index) {
            return Container(
              height: widget.itemHeight,
              margin: EdgeInsets.only(
                bottom: index == widget.itemCount - 1 ? 0 : AppSpacing.sm,
              ),
              decoration: BoxDecoration(
                color: fill,
                borderRadius: AppRadii.card,
                border: Border.all(color: AppColors.border),
              ),
            );
          }),
        );
      },
    );
  }
}
