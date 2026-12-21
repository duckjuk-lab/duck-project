import { useState } from 'react';
import { View } from 'react-native';
import { useQueryClient } from '@tanstack/react-query';
import { notificationSummary } from '@dukbune/core';
import { usePlatform } from '@dukbune/platform';
import { ConfirmSheet, FlowScaffold, TextLink, space } from '@dukbune/ui';
import { routes, useNavigator } from '../app/navigation';
import { GroupTitle, SettingsRow } from '../my/parts';
import { usePushPrefs, visiblePushCount } from './NotificationSettingsScreen';

/**
 * 설정. Flutter: settings/presentation/settings_screen.dart
 * 토스 미니앱: 로그인·로그아웃은 토스가 맡으므로 로그아웃이 없고, 기기 알림을 쓰는 앱만 알림 설정이 보인다.
 */
export function SettingsScreen() {
  const nav = useNavigator();
  const platform = usePlatform();
  const qc = useQueryClient();
  const [askLogout, setAskLogout] = useState(false);
  const { prefs } = usePushPrefs();
  const canLogout = !platform.capabilities.signInMethods.includes('toss');

  const logout = async () => {
    await platform.auth.signOut().catch(() => undefined);
    qc.clear();
    nav.reset(routes.login);
  };

  return (
    <FlowScaffold title="설정" onLeading={nav.back}>
      <View style={{ paddingHorizontal: space.s20, paddingBottom: space.s40 }}>
        {platform.capabilities.localNotifications ? (
          <>
            <GroupTitle>알림</GroupTitle>
            <SettingsRow title="알림 설정" value={prefs ? notificationSummary(visiblePushCount(prefs)) : undefined} onPress={() => nav.push(routes.notificationSettings)} testID="settings-notifications" />
          </>
        ) : null}
        <GroupTitle>서비스</GroupTitle>
        <SettingsRow title="공지사항" onPress={() => nav.push(routes.notices)} />
        <SettingsRow title="약관 및 정책" onPress={() => nav.push(routes.terms)} />
        <SettingsRow title="오픈소스 라이선스" onPress={() => nav.push(routes.licenses)} />
        <SettingsRow title="앱 버전" value={platform.appVersion} testID="settings-version" />
        {canLogout ? (
          <>
            <GroupTitle>계정</GroupTitle>
            <SettingsRow title="로그아웃" onPress={() => setAskLogout(true)} />
          </>
        ) : null}
        <View style={{ height: space.s24 }} />
        <TextLink label="탈퇴하기" onPress={() => nav.push(routes.withdraw)} testID="settings-withdraw" />
      </View>
      <ConfirmSheet visible={askLogout} onClose={() => setAskLogout(false)} title="로그아웃할까요?" message="다시 로그인하면 포인트와 펫은 그대로 있어요." confirmLabel="로그아웃" onConfirm={() => void logout()} />
    </FlowScaffold>
  );
}
