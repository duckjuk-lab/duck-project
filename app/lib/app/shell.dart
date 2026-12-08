import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../core/design/app_icon.dart';
import '../core/design/tokens.dart';

/// 하단 탭바: 홈 / 혜택 / 펫 / MY
class AppShell extends StatelessWidget {
  const AppShell({super.key, required this.shell});

  final StatefulNavigationShell shell;

  static const _tabs = [
    (label: '홈', icon: AppIconData.home),
    (label: '혜택', icon: AppIconData.gift),
    (label: '펫', icon: AppIconData.duckFoot),
    (label: 'MY', icon: AppIconData.person),
  ];

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.viewPaddingOf(context).bottom;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        body: shell,
        bottomNavigationBar: DecoratedBox(
          decoration: const BoxDecoration(
            color: AppColors.surface,
            border: Border(top: BorderSide(color: AppColors.line)),
          ),
          child: Padding(
            padding: EdgeInsets.only(
              top: 10,
              bottom: math.max(bottomInset, 12),
            ),
            child: Row(
              children: [
                for (var i = 0; i < _tabs.length; i++)
                  Expanded(
                    child: _TabItem(
                      label: _tabs[i].label,
                      icon: _tabs[i].icon,
                      selected: shell.currentIndex == i,
                      onTap: () => shell.goBranch(
                        i,
                        initialLocation: i == shell.currentIndex,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _TabItem extends StatelessWidget {
  const _TabItem({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final AppIconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      selected: selected,
      button: true,
      label: label,
      excludeSemantics: true,
      child: InkResponse(
        onTap: onTap,
        radius: 36,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AppIcon(
              icon,
              size: 28,
              color: AppColors.tabInactive,
              filled: selected,
            ),
            const SizedBox(height: 4),
            Text(
              label,
              style: AppText.of(
                13,
                weight: W.semibold,
                color: AppColors.tabInactive,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
