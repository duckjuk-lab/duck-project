import { useState } from 'react';
import { ScrollView, View } from 'react-native';
import { useMutation, useQueryClient } from '@tanstack/react-query';
import { formatPoint, withdrawReasons, type WithdrawReason } from '@dukbune/core';
import { colors, FlowScaffold, PrimaryCta, radius, selectedStyle, Sheet, size, space, SquareCheck, SubtleButton, Tap, Text } from '@dukbune/ui';
import { useApi } from '../app/api';
import { routes, useNavigator } from '../app/navigation';
import { useFlags, useWallet } from '../app/server';

/**
 * 탈퇴: 사라지는 것 안내 → 이유(선택 1개) → 확인 → 서버 withdraw (기획서 3-11).
 * 서버가 회원·펫·알림을 지우고 로그인 연결을 끊는다. 되돌릴 수 없다.
 */
export function WithdrawScreen() {
  const nav = useNavigator();
  const api = useApi();
  const qc = useQueryClient();
  const wallet = useWallet();
  const flags = useFlags();
  const [reason, setReason] = useState<WithdrawReason | null>(null);
  const [understood, setUnderstood] = useState(false);
  const [asking, setAsking] = useState(false);
  const withdraw = useMutation({
    mutationFn: () => api.profile.withdraw(reason ?? undefined),
    onSuccess: () => {
      qc.clear();
      nav.reset(routes.root);
    },
  });
  const redemption = flags.data?.redemption ?? false;

  const lost = [wallet.data ? `포인트 ${formatPoint(wallet.data.points)}` : '모은 포인트', ...(redemption ? ['기프티콘 (받기 전·쓰기 전 것 포함)'] : []), '키우던 펫과 먹이'];

  const understoodLabel = redemption ? '포인트와 기프티콘이 모두 사라지는 걸 확인했어요' : '포인트와 펫이 모두 사라지는 걸 확인했어요';

  return (
    <FlowScaffold
      title="탈퇴하기"
      onLeading={() => nav.back()}
      bottom={<PrimaryCta label={withdraw.isPending ? '탈퇴하는 중…' : '탈퇴하기'} testID="withdraw-next" onPress={understood && !withdraw.isPending ? () => setAsking(true) : null} />}
    >
      <ScrollView contentContainerStyle={{ padding: space.s20, paddingBottom: space.s32 }}>
        <Text size="title3" weight="heavy" accessibilityRole="header">
          탈퇴하면 사라져요
        </Text>
        <View style={{ marginTop: space.s16, padding: space.s20, borderRadius: radius.card, backgroundColor: colors.bg, gap: space.s8 }}>
          {lost.map((l) => (
            <Text key={l} weight="semibold" accessibilityLabel={l}>
              {`· ${l}`}
            </Text>
          ))}
        </View>
        <Text size="label" color="sub" leading="normal" keepAll style={{ marginTop: space.s12 }}>
          {redemption ? '포인트는 탈퇴 전에 교환해 주세요. 같은 계정으로 다시 가입해도 돌아오지 않아요.' : '같은 계정으로 다시 가입해도 포인트와 펫은 돌아오지 않아요.'}
        </Text>

        <Text size="subtitle" weight="heavy" accessibilityRole="header" style={{ marginTop: space.s32 }}>
          떠나는 이유를 알려 주세요 (선택)
        </Text>
        <Text size="caption" color="sub" style={{ marginTop: space.s4 }}>
          누가 고른 건지는 남기지 않고, 더 나은 덕분에를 만드는 데만 써요
        </Text>
        <View style={{ marginTop: space.s12, gap: space.s8 }}>
          {withdrawReasons.map((r) => (
            <Tap
              key={r.id}
              onPress={() => setReason((cur) => (cur === r.id ? null : r.id))}
              checked={reason === r.id}
              accessibilityRole="radio"
              accessibilityLabel={r.label}
              style={{ paddingHorizontal: space.s16, paddingVertical: space.s14, borderRadius: radius.tile, ...selectedStyle(reason === r.id) }}
            >
              <Text weight="semibold">{r.label}</Text>
            </Tap>
          ))}
        </View>

        <Tap
          onPress={() => setUnderstood((u) => !u)}
          accessibilityRole="checkbox"
          checked={understood}
          accessibilityLabel={understoodLabel}
          testID="withdraw-understood"
          style={{ minHeight: size.iconButton, flexDirection: 'row', alignItems: 'center', marginTop: space.s16 }}
        >
          <SquareCheck checked={understood} />
          <Text weight="semibold" style={{ marginLeft: space.s10, flex: 1 }}>
            {understoodLabel}
          </Text>
        </Tap>
        {withdraw.isError ? (
          <Text size="label" color="danger" style={{ marginTop: space.s12 }} announce="show">
            탈퇴하지 못했어요. 잠시 뒤 다시 해 주세요
          </Text>
        ) : null}
      </ScrollView>

      <Sheet visible={asking} onClose={() => setAsking(false)}>
        <Text size="title3" weight="heavy" accessibilityRole="header">
          정말 탈퇴할까요?
        </Text>
        <Text color="sub" style={{ marginTop: space.s8 }}>
          탈퇴하면 되돌릴 수 없어요.
        </Text>
        <View style={{ height: space.s24 }} />
        <PrimaryCta
          label="탈퇴하기"
          testID="withdraw-confirm"
          onPress={() => {
            setAsking(false);
            withdraw.mutate();
          }}
        />
        <SubtleButton label="닫기" onPress={() => setAsking(false)} />
      </Sheet>
    </FlowScaffold>
  );
}
