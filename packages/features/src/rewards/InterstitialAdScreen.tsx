import { View } from 'react-native';
import { FlowScaffold, Text } from '@dukbune/ui';
import { useNavigator } from '../app/navigation';

const adHeight = 480;

/** 전면 광고 자리 (룰렛 결과 뒤 하루 1번). 광고 연동 전에는 닫을 수 있는 빈 화면. Flutter: core/ads InterstitialAdScreen */
export function InterstitialAdScreen() {
  const nav = useNavigator();
  return (
    <FlowScaffold leading="close" onLeading={nav.back}>
      <View style={{ height: adHeight, alignItems: 'center', justifyContent: 'center' }}>
        <Text size="title3" color="sub" accessibilityRole="header">
          광고
        </Text>
      </View>
    </FlowScaffold>
  );
}
