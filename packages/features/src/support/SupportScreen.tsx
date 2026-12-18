import { ScrollView, View } from 'react-native';
import { visibleFaqs, type FaqTopic } from '@dukbune/core';
import { colors, Emoji, FlowScaffold, radius, space, Tap, Text } from '@dukbune/ui';
import { routes, useNavigator } from '../app/navigation';
import { useFlags } from '../app/server';
import { Expandable } from '../my/parts';

/**
 * 고객센터: 1:1 문의 · 자주 묻는 질문. Flutter: support/presentation/support_screen.dart
 * 교환·충전소 질문은 그 기능이 켜진 채널에서만. 빠진 것: 카카오톡 채널 연결(외부 링크 열기를 플랫폼에 더할 때)
 */
export function SupportScreen() {
  const nav = useNavigator();
  const flags = useFlags();
  const list = visibleFaqs({ redemption: flags.data?.redemption ?? false, offerwall: flags.data?.offerwall ?? false });
  const topics = [...new Set(list.map((f) => f.topic))] as FaqTopic[];

  return (
    <FlowScaffold title="고객센터" onLeading={() => nav.back()}>
      <ScrollView contentContainerStyle={{ paddingBottom: space.s32 }}>
        <View style={{ padding: space.s20 }}>
          <Tap
            onPress={() => nav.push(routes.inquiry)}
            testID="support-inquiry"
            accessibilityLabel="1:1 문의하기, 답변은 알림함으로"
            style={{ flexDirection: 'row', alignItems: 'center', padding: space.s20, borderRadius: radius.card, backgroundColor: colors.bg }}
          >
            <Emoji name="speech-balloon" size={32} />
            <View style={{ marginLeft: space.s12 }}>
              <Text size="bodyLarge" weight="heavy">
                1:1 문의하기
              </Text>
              <Text size="caption" color="sub" style={{ marginTop: space.s2 }}>
                답변은 알림함으로
              </Text>
            </View>
          </Tap>
        </View>
        <Text size="title5" weight="heavy" style={{ paddingHorizontal: space.s20, paddingBottom: space.s8 }}>
          자주 묻는 질문
        </Text>
        {topics.flatMap((topic) =>
          list
            .filter((f) => f.topic === topic)
            .map((f) => (
              <Expandable key={f.question} title={f.question} meta={topic}>
                <Text color="sub" leading="normal" keepAll>
                  {f.answer}
                </Text>
              </Expandable>
            )),
        )}
      </ScrollView>
    </FlowScaffold>
  );
}
