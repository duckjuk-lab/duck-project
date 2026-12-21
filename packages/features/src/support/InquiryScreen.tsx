import { useState } from 'react';
import { TextInput, View } from 'react-native';
import { useMutation } from '@tanstack/react-query';
import { rejectReason } from '@dukbune/api';
import { inquiryKinds, inquiryMaxLength, inquiryReady, type InquiryKind } from '@dukbune/core';
import { ChipTabs, FlowScaffold, PrimaryCta, SubtleButton, Text, colors, fontSize, leading, radius, showComingSoon, showToast, space } from '@dukbune/ui';
import { useApi } from '../app/api';
import { useNavigator } from '../app/navigation';

const bodyMinHeight = 138;

/** 1:1 문의: 종류 · 내용 · 스크린샷. 서버 support_inquiries 에 남기고 답변은 알림함으로. Flutter: SupportAskScreen */
export function InquiryScreen() {
  const nav = useNavigator();
  const api = useApi();
  const [kind, setKind] = useState<InquiryKind>('points');
  const [body, setBody] = useState('');
  const send = useMutation({
    mutationFn: () => api.support.send(kind, body),
    onSuccess: () => {
      showToast('문의를 보냈어요. 답변은 알림함으로 드려요');
      nav.back();
    },
  });
  const error = send.isError
    ? rejectReason(send.error) === 'too_many_inquiries'
      ? '오늘은 문의를 더 남길 수 없어요. 내일 다시 보내 주세요'
      : '문의를 보내지 못했어요. 잠시 뒤 다시 보내 주세요'
    : null;

  return (
    <FlowScaffold
      title="1:1 문의"
      onLeading={nav.back}
      bottom={<PrimaryCta label={send.isPending ? '보내는 중…' : '보내기'} testID="inquiry-send" onPress={inquiryReady(body) && !send.isPending ? () => send.mutate() : null} />}
    >
      <View style={{ paddingHorizontal: space.s20, paddingTop: space.s8 }}>
        <Text size="subtitle" weight="heavy" accessibilityRole="header" style={{ marginBottom: space.s10 }}>
          어떤 문의인가요?
        </Text>
        <ChipTabs items={inquiryKinds} value={kind} onChange={setKind} paddingHorizontal={0} />
        <Text size="subtitle" weight="heavy" accessibilityRole="header" style={{ marginTop: space.s24, marginBottom: space.s10 }}>
          내용
        </Text>
        <TextInput
          value={body}
          onChangeText={setBody}
          multiline
          maxLength={inquiryMaxLength}
          placeholder="언제, 어떤 화면에서 무슨 일이 있었는지 알려 주세요"
          placeholderTextColor={colors.sub}
          accessibilityLabel="문의 내용"
          testID="inquiry-body"
          textAlignVertical="top"
          style={{ minHeight: bodyMinHeight, backgroundColor: colors.bg, borderRadius: radius.cardSm, paddingHorizontal: space.s16, paddingVertical: space.s14, fontSize: fontSize.body, lineHeight: Math.round(fontSize.body * leading.base), letterSpacing: fontSize.body * -0.02, color: colors.ink }}
        />
        <Text size="caption2" color="sub" align="right" accessibilityLabel={`${inquiryMaxLength}자 중 ${body.length}자 썼어요`} style={{ marginTop: space.s4, marginRight: space.s16 }}>
          {`${body.length}/${inquiryMaxLength}`}
        </Text>
        {error ? (
          <Text size="label" color="danger" announce="show" style={{ marginTop: space.s8 }}>
            {error}
          </Text>
        ) : null}
        <View style={{ marginTop: space.s12, marginBottom: space.s24 }}>
          <SubtleButton label="스크린샷 첨부" onPress={showComingSoon} />
        </View>
      </View>
    </FlowScaffold>
  );
}
