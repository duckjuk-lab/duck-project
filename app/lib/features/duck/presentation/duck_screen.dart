import 'package:material_ui/material_ui.dart';

import '../../../core/ui/placeholder_screen.dart';

class DuckScreen extends StatelessWidget {
  const DuckScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const PlaceholderScreen(
      title: '오리',
      description: 'S1: 오리 육성·꾸미기. 터치는 로컬 처리 후 비금전성 상태만 배치 저장',
    );
  }
}
