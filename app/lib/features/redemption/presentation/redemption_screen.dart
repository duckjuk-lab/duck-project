import 'package:material_ui/material_ui.dart';

import '../../../core/ui/placeholder_screen.dart';

class RedemptionScreen extends StatelessWidget {
  const RedemptionScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const PlaceholderScreen(
      title: '교환소',
      description: 'S2: 교환소 모의 구현. 차감은 서버 RPC request_redemption',
    );
  }
}
