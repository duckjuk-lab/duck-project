import { useState } from 'react';
import { ScrollView, View } from 'react-native';
import { usePlatform } from '@dukbune/platform';
import { visibleFaqs, type FaqTopic } from '@dukbune/core';
import { colors, Emoji, FlowScaffold, radius, space, Tap, Text, type EmojiName } from '@dukbune/ui';
import { routes, useNavigator } from '../app/navigation';
import { useFlags } from '../app/server';
import { Expandable } from '../my/parts';

/**
 * 고객센터: 1:1 문의 · 자주 묻는 질문. Flutter: support/presentation/support_screen.dart
 * 교환·충전소 질문은 그 기능이 켜진 채널에서만. 카카오톡 채널은 앱 밖 링크라 독립 앱에만 보인다 (토스는 intoss:// 밖으로 못 보낸다).
 * 채널을 열기 전이라 Flutter 처럼 '곧 열어요' 안내만 한다. 채널 주소가 생기면 platform 에 링크 열기를 더한다.
 */
export function SupportScreen() {
  const nav = useNavigator();
  const flags = useFlags();
  const list = visibleFaqs({ redemption: flags.data?.redemption ?? false, offerwall: flags.data?.offerwall ?? false });
  const topics = [...new Set(list.map((f) => f.topic))] as FaqTopic[];
  const { capabilities } = usePlatform();
  const [notice, setNotice] = useState<string | null>(null);

  return (
    <FlowScaffold title="고객센터" onLeading={() => nav.back()}>
      <ScrollView contentContainerStyle={{ paddingBottom: space.s32 }}>
        <View style={{ padding: space.s20, flexDirection: 'row', gap: space.s10 }}>
          <ChannelTile emoji="speech-balloon" title="1:1 문의하기" sub="답변은 알림함으로" onPress={() => nav.push(routes.inquiry)} testID="support-inquiry" />
          {capabilities.externalLinks ? (
            <ChannelTile emoji="bell" title="카카오톡 채널" sub="평일 10~18시" onPress={() => setNotice('카카오톡 채널은 곧 열어요. 지금은 1:1 문의를 이용해 주세요')} testID="support-kakao" />
          ) : null}
        </View>
        {notice ? (
          <Text size="label" color="sub" align="center" style={{ marginBottom: space.s12, paddingHorizontal: space.s20 }} accessibilityLiveRegion="polite">
            {notice}
          </Text>
        ) : null}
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

function ChannelTile({ emoji, title, sub, onPress, testID }: { emoji: EmojiName; title: string; sub: string; onPress: () => void; testID: string }) {
  return (
    <Tap
      onPress={onPress}
      testID={testID}
      accessibilityLabel={`${title}, ${sub}`}
      style={{ flex: 1, flexDirection: 'row', alignItems: 'center', padding: space.s16, borderRadius: radius.card, backgroundColor: colors.bg }}
    >
      <Emoji name={emoji} size={28} />
      <View style={{ marginLeft: space.s10, flexShrink: 1 }}>
        <Text size="bodyLarge" weight="heavy">
          {title}
        </Text>
        <Text size="caption" color="sub" style={{ marginTop: space.s2 }}>
          {sub}
        </Text>
      </View>
    </Tap>
  );
}
