import 'package:material_ui/material_ui.dart';

import '../../../core/ui/placeholder_screen.dart';

class AuthScreen extends StatelessWidget {
  const AuthScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const PlaceholderScreen(
      title: '로그인',
      description: 'S1: 가입·로그인 (로그인 방식 확정 후 구현)',
    );
  }
}
