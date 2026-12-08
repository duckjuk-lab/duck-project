import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router.dart';
import '../../../core/config/env.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  static const _entries = [
    (label: '오리', route: AppRoutes.duck, icon: Icons.egg_alt_outlined),
    (label: '미션', route: AppRoutes.missions, icon: Icons.task_alt),
    (label: '포인트', route: AppRoutes.rewards, icon: Icons.savings_outlined),
    (label: '교환소', route: AppRoutes.redemption, icon: Icons.redeem),
    (label: '반려동물', route: AppRoutes.pets, icon: Icons.pets),
    (label: '로그인', route: AppRoutes.login, icon: Icons.login),
    (label: '설정', route: AppRoutes.settings, icon: Icons.settings_outlined),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('홈 · ${Env.appEnv.name}')),
      body: ListView(
        children: [
          for (final entry in _entries)
            ListTile(
              leading: Icon(entry.icon),
              title: Text(entry.label),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => context.push(entry.route),
            ),
        ],
      ),
    );
  }
}
