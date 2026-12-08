import 'package:material_ui/material_ui.dart';

import '../../../core/ui/placeholder_screen.dart';

class MissionsScreen extends StatelessWidget {
  const MissionsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const PlaceholderScreen(
      title: '미션',
      description: 'S2: 출석·미션. 지급은 서버 RPC claim_mission 이 결정',
    );
  }
}
