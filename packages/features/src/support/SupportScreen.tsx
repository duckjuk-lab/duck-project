import { View } from 'react-native';
import { usePlatform } from '@dukbune/platform';
import { visibleFaqs } from '@dukbune/core';
import { FlowScaffold, Icon, Tap, Text, colors, radius, showToast, space, type IconName } from '@dukbune/ui';
import { routes, useNavigator } from '../app/navigation';
import { useFlags } from '../app/server';
import { Expandable } from '../my/parts';

/**
 * 고객센터: 1:1 문의 · 카카오톡 채널 · 자주 묻는 질문. Flutter: support/presentation/support_screen.dart
 * 교환·충전소 질문은 그 기능이 켜진 채널에서만. 카카오톡 채널은 앱 밖 링크라 독립 앱에만 보인다.
 */
export function SupportScreen() {
  const nav = useNavigator();
  const flags = useFlags();
  const { capabilities } = usePlatform();
  const faqs = visibleFaqs({ redemption: flags.data?.redemption ?? false, offerwall: flags.data?.offerwall ?? false });
  return (
    <FlowScaffold title="고객센터" onLeading={nav.back}>
      <View style={{ paddingHorizontal: space.s20, paddingTop: space.s8, paddingBottom: space.s32 }}>
        <View style={{ flexDirection: 'row', gap: space.s10, marginBottom: space.s32 }}>
          <Channel icon="notice" label="1:1 문의하기" sub="답변은 알림함으로" onPress={() => nav.push(routes.inquiry)} testID="support-inquiry" />
          {capabilities.externalLinks ? <Channel icon="bell" label="카카오톡 채널" sub="평일 10~18시" onPress={() => showToast('카카오톡 채널은 곧 열어요. 지금은 1:1 문의를 이용해 주세요')} testID="support-kakao" /> : null}
        </View>
        <Text size="title3" weight="heavy" accessibilityRole="header" style={{ marginBottom: space.s4 }}>
          자주 묻는 질문
        </Text>
        {faqs.map((f) => (
          <Expandable key={f.question} title={f.question} above={f.topic}>
            <Text color="sub" leading="normal" keepAll>
              {f.answer}
            </Text>
          </Expandable>
        ))}
      </View>
    </FlowScaffold>
  );
}

function Channel({ icon, label, sub, onPress, testID }: { icon: IconName; label: string; sub: string; onPress: () => void; testID: string }) {
  return (
    <Tap onPress={onPress} testID={testID} accessibilityLabel={`${label}, ${sub}`} style={{ flex: 1, padding: space.s16, borderRadius: radius.cardSm, backgroundColor: colors.bg }}>
      <Icon name={icon} color="primaryStrong" />
      <Text size="bodyLarge" weight="heavy" style={{ marginTop: space.s10 }}>
        {label}
      </Text>
      <Text size="caption" color="sub" style={{ marginTop: space.s2 }}>
        {sub}
      </Text>
    </Tap>
  );
}
