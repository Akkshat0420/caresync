import 'package:caresync_staff/app/theme/app_colors.dart';
import 'package:caresync_staff/core/widgets/offline_banner.dart';
import 'package:flutter/material.dart';

/// Consistent CareSync page scaffold with Mineral Forest AppBar and offline awareness.
class CareSyncScaffold extends StatelessWidget {
  const CareSyncScaffold({
    super.key,
    required this.body,
    this.title,
    this.titleWidget,
    this.actions,
    this.floatingActionButton,
    this.bottomNavigationBar,
    this.showBackButton = true,
  });

  final Widget body;
  final String? title;
  final Widget? titleWidget;
  final List<Widget>? actions;
  final Widget? floatingActionButton;
  final Widget? bottomNavigationBar;
  final bool showBackButton;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.warmIvory,
      appBar: (title != null || titleWidget != null || actions != null)
          ? AppBar(
              automaticallyImplyLeading: showBackButton,
              title: titleWidget ?? Text(title ?? ''),
              actions: actions,
              bottom: const PreferredSize(
                preferredSize: Size.fromHeight(1),
                child: Divider(height: 1, color: AppColors.border),
              ),
            )
          : null,
      body: Column(
        children: <Widget>[
          const OfflineBanner(),
          Expanded(child: body),
        ],
      ),
      floatingActionButton: floatingActionButton,
      bottomNavigationBar: bottomNavigationBar,
    );
  }
}
