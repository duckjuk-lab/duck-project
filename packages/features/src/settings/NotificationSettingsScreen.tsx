import { ScrollView, Switch, View } from 'react-native';
import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { defaultPushPrefs, pushKinds, togglePush, withLockedPush, type PushKind, type PushKindInfo } from '@dukbune/core';
import { usePlatform } from '@dukbune/platform';
import { colors, FlowScaffold, space, Text } from '@dukbune/ui';
import { useNavigator } from '../app/navigation';
import { GroupGap, GroupTitle } from '../my/parts';

/** 기기에 두는 알림 설정 키 (Flutter 도 이 휴대폰에만 남긴다) */
export const pushPrefsKey = 'pushPrefs';
const prefsQueryKey = ['pushPrefs'] as const;

/** 저장된 알림 설정. 저장한 적 없으면 기본값 (혜택 소식은 꺼 둔다: 광고성 수신 동의를 따로 받을 때 켠다) */
export function usePushPrefs() {
  const { storage } = usePlatform();
  const qc = useQueryClient();
  const prefs = useQuery({
    queryKey: prefsQueryKey,
    queryFn: async () => {
      const raw = await storage.getItem(pushPrefsKey);
      if (!raw) return defaultPushPrefs(false);
      try {
        return withLockedPush(JSON.parse(raw) as PushKind[]);
      } catch {
        return defaultPushPrefs(false);
      }
    },
    staleTime: Infinity,
  });
  const toggle = useMutation({
    mutationFn: async (kind: PushKind) => {
      const next = togglePush(prefs.data ?? defaultPushPrefs(false), kind);
      qc.setQueryData(prefsQueryKey, next);
      await storage.setItem(pushPrefsKey, JSON.stringify([...next]));
    },
  });
  return { prefs: prefs.data, toggle };
}

/**
 * 알림 설정. Flutter: settings/presentation/settings_screen.dart 알림 묶음 (기획서 2-4, 3-12)
 * 기프티콘 도착·만료, 포인트 소멸은 끌 수 없다 (항상 켜짐). 밥 시간은 끼니마다 켜고 끈다.
 * 설정만 기기에 남긴다. 실제 예약은 독립 앱의 알림 어댑터가 이 값을 읽어 맞춘다.
 */
export function NotificationSettingsScreen() {
  const nav = useNavigator();
  const { prefs, toggle } = usePushPrefs();
  const rows = (list: readonly PushKindInfo[]) =>
    list.map((k) => <PushRow key={k.id} info={k} on={prefs?.has(k.id) ?? false} onToggle={() => toggle.mutate(k.id)} />);
  return (
    <FlowScaffold title="알림 설정" onLeading={() => nav.back()}>
      <ScrollView contentContainerStyle={{ paddingBottom: space.s32 }}>
        <GroupTitle>밥 시간</GroupTitle>
        {rows(pushKinds.filter((k) => k.meal))}
        <GroupGap />
        <GroupTitle>알림</GroupTitle>
        {rows(pushKinds.filter((k) => !k.meal))}
        <Text size="caption" color="sub" leading="normal" keepAll style={{ paddingHorizontal: space.s20, marginTop: space.s16 }}>
          알림은 하루 3번까지, 밤 9시부터 아침 8시까지는 보내지 않아요. 기프티콘과 포인트를 잃지 않도록 일부 알림은 끌 수 없어요.
        </Text>
      </ScrollView>
    </FlowScaffold>
  );
}

function PushRow({ info, on, onToggle }: { info: PushKindInfo; on: boolean; onToggle: () => void }) {
  return (
    <View
      accessible={info.locked}
      accessibilityLabel={info.locked ? `${info.title}, 항상 켜짐, ${info.description}` : undefined}
      style={{ flexDirection: 'row', alignItems: 'center', paddingHorizontal: space.s20, paddingVertical: space.s12, minHeight: 64 }}
    >
      <View style={{ flex: 1, marginRight: space.s12 }}>
        <Text size="body" weight="semibold">
          {info.title}
        </Text>
        <Text size="caption" color="sub" keepAll style={{ marginTop: space.s2 }}>
          {info.description}
        </Text>
      </View>
      {info.locked ? (
        <Text size="label" color="sub">
          항상 켜짐
        </Text>
      ) : (
        <Switch
          value={on}
          onValueChange={onToggle}
          accessibilityLabel={info.title}
          testID={`push-${info.id}`}
          trackColor={{ false: colors.line, true: colors.primary }}
          thumbColor={colors.surface}
        />
      )}
    </View>
  );
}
