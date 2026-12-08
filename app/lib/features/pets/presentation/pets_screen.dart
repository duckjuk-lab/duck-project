import 'package:material_ui/material_ui.dart';

import '../../../core/ui/placeholder_screen.dart';

class PetsScreen extends StatelessWidget {
  const PetsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const PlaceholderScreen(
      title: '반려동물',
      description: 'S3: 양육 여부 선택, 펫 프로필, 반려용품 혜택',
    );
  }
}
