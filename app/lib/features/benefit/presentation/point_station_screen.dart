import 'package:material_ui/material_ui.dart';

import '../../../app/router.dart';
import '../../../core/design/flow_scaffold.dart';
import '../../../core/design/tokens.dart';
import '../../../core/design/widgets.dart';
import '../application/offerwall.dart';
import 'offer_row.dart';

/// 포인트 충전소 전체 목록. 종류별로 골라 볼 수 있다.
class PointStationScreen extends StatefulWidget {
  const PointStationScreen({super.key});

  @override
  State<PointStationScreen> createState() => _PointStationScreenState();
}

class _PointStationScreenState extends State<PointStationScreen> {
  /// null 이면 전체
  OfferKind? _kind;

  @override
  Widget build(BuildContext context) {
    final offers = [
      for (final o in sampleOffers)
        if (_kind == null || o.kind == _kind) o,
    ];

    return FlowScaffold(
      title: '포인트 충전소',
      onLeading: () => context.closeFlow(AppRoutes.benefit),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpace.s20,
              AppSpace.s4,
              AppSpace.s20,
              AppSpace.s16,
            ),
            child: Text(
              '미션을 하면 포인트를 받아요. 확인까지 시간이 걸릴 수 있어요.',
              style: AppText.of(AppFontSize.label, color: AppColors.sub),
            ),
          ),
          ChoiceChipRow<OfferKind?>(
            values: const [null, ...OfferKind.values],
            selected: _kind,
            label: (k) => k?.label ?? '전체',
            onSelected: (k) => setState(() => _kind = k),
          ),
          const SizedBox(height: AppSpace.s8),
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpace.s20,
              0,
              AppSpace.s20,
              AppSpace.s32,
            ),
            child: Column(
              children: [
                for (final (i, o) in offers.indexed)
                  OfferRow(offer: o, showDivider: i < offers.length - 1),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
