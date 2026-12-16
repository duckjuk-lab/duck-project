import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../core/design/app_icon.dart';
import '../core/design/tokens.dart';
import '../features/onboarding/presentation/birth_year_picker.dart';
import '../features/rewards/presentation/mission_box_sheet.dart';

/// 하단 탭바: 홈 / 혜택 / 펫 / MY
class AppShell extends StatelessWidget {
  const AppShell({super.key, required this.shell});

  final StatefulNavigationShell shell;

  static const _tabs = [
    (label: '홈', icon: AppIconData.home),
    (label: '혜택', icon: AppIconData.gift),
    (label: '펫', icon: AppIconData.paw),
    (label: 'MY', icon: AppIconData.person),
  ];

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.viewPaddingOf(context).bottom;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: appOverlayStyle,
      child: BirthYearAsk(
        child: MissionBoxArrival(
          child: Scaffold(
            body: shell,
            bottomNavigationBar: DecoratedBox(
              decoration: const BoxDecoration(
                color: AppColors.surface,
                border: Border(top: BorderSide(color: AppColors.line)),
              ),
              child: Padding(
                padding: EdgeInsets.only(
                  top: AppSpace.s10,
                  bottom: math.max(bottomInset, AppSpace.s12),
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
        radius: _rippleRadius,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AppIcon(
              icon,
              size: AppIconSize.xl,
              color: AppColors.tabInactive,
              filled: selected,
            ),
            const SizedBox(height: AppSpace.s4),
            Text(
              label,
              style: AppText.of(
                AppFontSize.caption,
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

/// 탭 버튼을 눌렀을 때 물결이 퍼지는 반지름
const _rippleRadius = 36.0;
