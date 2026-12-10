import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'app_icon.dart';
import 'tokens.dart';
import 'widgets.dart';

enum FlowLeading { back, close, none }

/// 탭 바깥의 전체 화면 (온보딩, 보상 결과, 교환).
/// 위: 뒤로/닫기 + 제목, 가운데: 스크롤 본문, 아래: 고정 버튼 영역.
class FlowScaffold extends StatelessWidget {
  const FlowScaffold({
    super.key,
    required this.body,
    this.title = '',
    this.leading = FlowLeading.back,
    this.onLeading,
    this.header,
    this.bottom,
    this.bottomPadding = 16,
  });

  final Widget body;
  final String title;
  final FlowLeading leading;
  final VoidCallback? onLeading;

  /// 기본 헤더 대신 쓸 위젯 (온보딩 단계 표시 등)
  final Widget? header;
  final Widget? bottom;
  final double bottomPadding;

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: appOverlayStyle,
      child: Scaffold(
        backgroundColor: AppColors.surface,
        body: SafeArea(
          child: Column(
            children: [
              header ??
                  FlowHeader(
                    title: title,
                    leading: leading,
                    onLeading: onLeading,
                  ),
              Expanded(child: SingleChildScrollView(child: body)),
              if (bottom != null)
                Padding(
                  padding: EdgeInsets.fromLTRB(
                    AppSpace.s20,
                    AppSpace.s8,
                    AppSpace.s20,
                    bottomPadding,
                  ),
                  child: bottom,
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class FlowHeader extends StatelessWidget {
  const FlowHeader({
    super.key,
    this.title = '',
    this.leading = FlowLeading.back,
    this.onLeading,
    this.trailing,
  });

  final String title;
  final FlowLeading leading;
  final VoidCallback? onLeading;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: AppSize.header,
      width: double.infinity,
      child: Stack(
        alignment: Alignment.center,
        children: [
          if (title.isNotEmpty)
            Semantics(
              header: true,
              child: Text(
                title,
                style: AppText.of(AppFontSize.title5, weight: W.heavy),
              ),
            ),
          if (leading != FlowLeading.none)
            Positioned(
              left: AppSpace.s8,
              child: HeaderIconButton(
                icon: leading == FlowLeading.back
                    ? AppIconData.back
                    : AppIconData.close,
                label: leading == FlowLeading.back ? '뒤로' : '닫기',
                onTap: onLeading ?? () => Navigator.of(context).maybePop(),
              ),
            ),
          if (trailing != null)
            Positioned(right: AppSpace.s12, child: trailing!),
        ],
      ),
    );
  }
}

class HeaderIconButton extends StatelessWidget {
  const HeaderIconButton({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final AppIconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Pressable(
      onTap: onTap,
      width: AppSize.iconButton,
      height: AppSize.iconButton,
      radius: AppRadius.pill,
      semanticLabel: label,
      child: Center(child: AppIcon(icon, size: AppIconSize.xl)),
    );
  }
}
