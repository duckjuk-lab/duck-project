import { View } from 'react-native';
import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { dailyPushLimit, defaultPushPrefs, pushKinds, togglePush, withLockedPush, type PushKind, type PushKindInfo } from '@dukbune/core';
import { usePlatform } from '@dukbune/platform';
import { FlowScaffold, Icon, Tap, Text, TitleSub, colors, radius, space } from '@dukbune/ui';
import { useNavigator } from '../app/navigation';

const switchWidth = 52;
const switchHeight = 32;
const knobOn = 24;
const knobOff = 16;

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

/** "5개 켜짐" 의 수: 켜고 끌 수 있는 알림만 센다 (항상 켜진 것까지 세면 모두 꺼도 3개로 보인다) */
export const visiblePushCount = (prefs: ReadonlySet<PushKind>) => pushKinds.filter((k) => !k.locked && prefs.has(k.id)).length;

/** 알림 설정. Flutter: settings/presentation/settings_screen.dart NotificationSettingsScreen */
export function NotificationSettingsScreen() {
  const nav = useNavigator();
  const { prefs, toggle } = usePushPrefs();
  const rows = (meal: boolean) => pushKinds.filter((k) => !!k.meal === meal).map((k) => <PushRow key={k.id} info={k} on={prefs?.has(k.id) ?? false} onToggle={() => toggle.mutate(k.id)} />);
  return (
    <FlowScaffold title="알림 설정" onLeading={nav.back}>
      <View style={{ paddingHorizontal: space.s20, paddingTop: space.s8, paddingBottom: space.s40 }}>
        <View style={{ flexDirection: 'row', alignItems: 'center', padding: space.s16, borderRadius: radius.tile, backgroundColor: colors.bg, marginBottom: space.s8 }}>
          <Icon name="bell" size="md" strokeWidth="light" />
          <Text weight="semibold" keepAll style={{ flex: 1, marginLeft: space.s10 }}>{`알림은 하루 최대 ${dailyPushLimit}번까지만 보내요`}</Text>
        </View>
        {rows(false)}
        <Text size="label" weight="bold" color="sub" accessibilityRole="header" style={{ marginTop: space.s16 }}>
          밥 시간 알림
        </Text>
        {rows(true)}
      </View>
    </FlowScaffold>
  );
}

/** 줄 어디를 눌러도 켜고 끈다 */
function PushRow({ info, on, onToggle }: { info: PushKindInfo; on: boolean; onToggle: () => void }) {
  // 받은 기프티콘과 포인트를 잃지 않게 끌 수 없는 알림
  if (info.locked) {
    return (
      <View accessible accessibilityLabel={`${info.title}, 항상 켜짐, ${info.description}`} testID={`push-${info.id}`} style={{ flexDirection: 'row', alignItems: 'center', paddingVertical: space.s16 }}>
        <View style={{ flex: 1, marginRight: space.s12 }}>
          <TitleSub title={info.title} sub={info.description} titleSize="subtitle" titleWeight="semibold" subSize="label" gap={space.s4} />
        </View>
        <Text size="label" weight="bold" color="sub">
          항상 켜짐
        </Text>
      </View>
    );
  }
  return (
    <Tap onPress={onToggle} accessibilityRole="switch" checked={on} accessibilityLabel={`${info.title}, ${info.description}`} testID={`push-${info.id}`} style={{ flexDirection: 'row', alignItems: 'center', paddingVertical: space.s16 }}>
      <View style={{ flex: 1, marginRight: space.s12 }}>
        <TitleSub title={info.title} sub={info.description} titleSize="subtitle" titleWeight="semibold" subSize="label" gap={space.s4} />
      </View>
      <View style={{ marginRight: space.s4 }}>
        <PushSwitch on={on} />
      </View>
    </Tap>
  );
}

/** 모든 앱에서 같은 모양의 스위치 (누르는 일은 줄이 맡는다) */
function PushSwitch({ on }: { on: boolean }) {
  return (
    <View style={{ width: switchWidth, height: switchHeight, borderRadius: radius.pill, backgroundColor: on ? colors.primary : colors.line, justifyContent: 'center', paddingLeft: space.s8, paddingRight: space.s4, alignItems: on ? 'flex-end' : 'flex-start' }}>
      <View style={{ width: on ? knobOn : knobOff, height: on ? knobOn : knobOff, borderRadius: radius.pill, backgroundColor: colors.surface }} />
    </View>
  );
}
