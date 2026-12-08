import 'package:material_ui/material_ui.dart';

import '../../../core/ui/placeholder_screen.dart';

class RewardsScreen extends StatelessWidget {
  const RewardsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const PlaceholderScreen(
      title: '포인트',
      description: 'S2: 육성 재화·교환 포인트 잔액과 거래내역 (페이지네이션)',
    );
  }
}
