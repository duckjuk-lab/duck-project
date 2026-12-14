import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'phone_frame.dart';
import 'router.dart';
import 'theme.dart';

class DuckApp extends ConsumerWidget {
  const DuckApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return MaterialApp.router(
      title: '덕분에',
      theme: buildAppTheme(),
      routerConfig: ref.watch(routerProvider),
      debugShowCheckedModeBanner: false,
      // 시스템 글자 크기는 1.3배까지만 따른다. 그 이상은 고정 높이 카드가 깨진다.
      builder: (context, child) => PhoneFrame(
        child: MediaQuery.withClampedTextScaling(
          maxScaleFactor: 1.3,
          child: child!,
        ),
      ),
    );
  }
}
