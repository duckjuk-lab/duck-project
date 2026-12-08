import 'package:material_ui/material_ui.dart';

import '../../../core/ui/placeholder_screen.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const PlaceholderScreen(title: '설정', description: '개인정보·약관 동의·탈퇴');
  }
}
