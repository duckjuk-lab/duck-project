import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router.dart';
import '../../../core/design/widgets.dart';
import '../../pet/application/pet.dart';
import '../../pet/presentation/feed_action.dart';

/// 보상 화면 공통 CTA: "먹이 1개 (펫 이름)에게 바로 주기" → 먹이 주고 펫 탭으로
class FeedNowCta extends ConsumerWidget {
  const FeedNowCta({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final name = ref.watch(petProvider.select((p) => p.name));
    return PrimaryCta(
      label: '먹이 1개 $name에게 바로 주기',
      onPressed: () {
        if (feedPet(context, ref)) context.go(AppRoutes.pet);
      },
    );
  }
}
