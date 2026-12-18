import { useState } from 'react';
import { ScrollView, View } from 'react-native';
import { useQueryClient } from '@tanstack/react-query';
import { usePlatform } from '@dukbune/platform';
import { FlowScaffold, PrimaryCta, Sheet, space, SubtleButton, Text } from '@dukbune/ui';
import { routes, useNavigator } from '../app/navigation';
import { GroupGap, GroupTitle, MenuRow } from '../my/parts';

/**
 * 설정. Flutter: settings/presentation/settings_screen.dart
 * 로그아웃은 우리 로그인을 쓰는 앱만 (미니앱은 토스 로그인이라 없다).
 * 빠진 것: 알림 설정(기기 알림을 쓰는 앱만), 오픈소스 라이선스·앱 버전(앱 빌드 정보가 생기면)
 */
export function SettingsScreen() {
  const nav = useNavigator();
  const platform = usePlatform();
  const qc = useQueryClient();
  const [askLogout, setAskLogout] = useState(false);
  const canLogout = !platform.capabilities.signInMethods.includes('toss');

  const logout = async () => {
    setAskLogout(false);
    await platform.auth.signOut().catch(() => undefined);
    qc.clear();
    nav.reset(routes.root);
  };

  return (
    <FlowScaffold title="설정" onLeading={() => nav.back()}>
      <ScrollView>
        <GroupTitle>서비스</GroupTitle>
        <MenuRow title="공지사항" onPress={() => nav.push(routes.notices)} />
        <MenuRow title="약관 및 정책" onPress={() => nav.push(routes.terms)} />
        <MenuRow title="고객센터" onPress={() => nav.push(routes.support)} />
        <GroupGap />
        <GroupTitle>계정</GroupTitle>
        {canLogout ? <MenuRow title="로그아웃" onPress={() => setAskLogout(true)} /> : null}
        <MenuRow title="탈퇴하기" danger onPress={() => nav.push(routes.withdraw)} testID="settings-withdraw" />
      </ScrollView>
      <Sheet visible={askLogout} onClose={() => setAskLogout(false)}>
        <Text size="title3" weight="heavy">
          로그아웃할까요?
        </Text>
        <Text color="sub" style={{ marginTop: space.s8 }}>
          다시 로그인하면 포인트와 펫은 그대로 있어요.
        </Text>
        <View style={{ height: space.s24 }} />
        <PrimaryCta label="로그아웃" onPress={() => void logout()} />
        <SubtleButton label="닫기" onPress={() => setAskLogout(false)} />
      </Sheet>
    </FlowScaffold>
  );
}
