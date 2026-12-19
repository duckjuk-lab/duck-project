import { useState } from 'react';
import { ScrollView, TextInput, View } from 'react-native';
import { useMutation } from '@tanstack/react-query';
import { rejectReason } from '@dukbune/api';
import { inquiryKinds, inquiryMaxLength, inquiryReady, type InquiryKind } from '@dukbune/core';
import { ChipTabs, colors, fontSize, FlowScaffold, PrimaryCta, radius, space, Text } from '@dukbune/ui';
import { useApi } from '../app/api';
import { useNavigator } from '../app/navigation';

const bodyMinHeight = 180;

/** 1:1 문의. 서버 support_inquiries 에 남기고, 답변은 알림함으로 간다 */
export function InquiryScreen() {
  const nav = useNavigator();
  const api = useApi();
  const [kind, setKind] = useState<InquiryKind>('points');
  const [body, setBody] = useState('');
  const [sent, setSent] = useState(false);
  const send = useMutation({ mutationFn: () => api.support.send(kind, body), onSuccess: () => setSent(true) });
  const error = send.isError
    ? rejectReason(send.error) === 'too_many_inquiries'
      ? '오늘은 문의를 더 남길 수 없어요. 내일 다시 보내 주세요'
      : '문의를 보내지 못했어요. 잠시 뒤 다시 보내 주세요'
    : null;

  if (sent) {
    return (
      <FlowScaffold title="1:1 문의" onLeading={() => nav.back()} bottom={<PrimaryCta label="확인" testID="inquiry-done" onPress={() => nav.back()} />}>
        <View style={{ padding: space.s20 }}>
          <Text size="title" weight="bold" announce="show">
            문의를 보냈어요
          </Text>
          <Text color="sub" style={{ marginTop: space.s8 }}>
            답변은 알림함으로 드려요
          </Text>
        </View>
      </FlowScaffold>
    );
  }

  return (
    <FlowScaffold
      title="1:1 문의"
      onLeading={() => nav.back()}
      bottom={<PrimaryCta label={send.isPending ? '보내는 중…' : '보내기'} testID="inquiry-send" onPress={inquiryReady(body) && !send.isPending ? () => send.mutate() : null} />}
    >
      <ScrollView contentContainerStyle={{ padding: space.s20 }} keyboardShouldPersistTaps="handled">
        <Text size="body" weight="bold" accessibilityRole="header">
          어떤 문의인가요?
        </Text>
        <View style={{ marginTop: space.s12 }}>
          <ChipTabs items={inquiryKinds} value={kind} onChange={setKind} />
        </View>
        <Text size="body" weight="bold" accessibilityRole="header" style={{ marginTop: space.s28 }}>
          내용
        </Text>
        <TextInput
          value={body}
          onChangeText={setBody}
          multiline
          maxLength={inquiryMaxLength}
          placeholder={'언제, 어떤 화면에서 생긴 일인지\n알려 주세요'}
          placeholderTextColor={colors.sub}
          accessibilityLabel="문의 내용"
          testID="inquiry-body"
          textAlignVertical="top"
          style={{ marginTop: space.s8, minHeight: bodyMinHeight, backgroundColor: colors.bg, borderRadius: radius.cardSm, padding: space.s16, fontSize: fontSize.body, color: colors.ink }}
        />
        <Text size="caption" color="sub" align="right" accessibilityLabel={`${inquiryMaxLength}자 중 ${body.length}자 썼어요`} style={{ marginTop: space.s6 }}>
          {`${body.length}/${inquiryMaxLength}`}
        </Text>
        {error ? (
          <Text size="label" color="danger" style={{ marginTop: space.s8 }} announce="show">
            {error}
          </Text>
        ) : null}
      </ScrollView>
    </FlowScaffold>
  );
}
