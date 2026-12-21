import { useState, type ReactNode } from 'react';
import { View } from 'react-native';
import { usePlatform } from '@dukbune/platform';
import { Emoji, FlowScaffold, GoogleG, KakaoSymbol, Tap, Text, colors, fontSize, radius, showToast, size, space, stroke, type ColorName } from '@dukbune/ui';
import { routes, useNavigator } from '../app/navigation';
import { useSampleStore } from '../sample/store';
import { HeaderSpace } from './parts';

const topSpace = 100;
const brandLogoSize = 22;

const logoBox = 132;
const logoEmoji = 104;

/** 로그인 (독립 앱만. 토스 미니앱은 토스로 들어온다). Flutter: onboarding/presentation/login_screen.dart */
export function LoginScreen() {
  const nav = useNavigator();
  const platform = usePlatform();
  const store = useSampleStore();
  /** 로그인 창이 떠 있는 동안 버튼을 또 누르지 못하게 한다 */
  const [busy, setBusy] = useState(false);
  const logIn = async (provider: 'kakao' | 'google') => {
    if (busy) return;
    if (!platform.capabilities.signInMethods.includes(provider)) return showToast(`${provider === 'kakao' ? '카카오' : 'Google'} 로그인은 곧 열려요`);
    setBusy(true);
    try {
      await platform.auth.signIn(provider);
      store.setState({ account: { name: '김덕분', provider } });
      nav.push(routes.agree);
    } catch {
      showToast('로그인하지 못했어요. 잠시 뒤 다시 시도해 주세요');
    } finally {
      setBusy(false);
    }
  };

  return (
    <FlowScaffold
      header={<HeaderSpace height={topSpace} />}
      bottom={
        <View>
          <LoginButton label="카카오 로그인" background="kakao" color="kakaoLabel" logo={<KakaoSymbol />} onPress={() => void logIn('kakao')} testID="login-kakao" />
          <View style={{ height: space.s10 }} />
          <LoginButton label="Google 계정으로 로그인" background="surface" color="ink" border="googleBorder" logo={<GoogleG />} onPress={() => void logIn('google')} testID="login-google" />
          <Text size="caption" color="sub" align="center" style={{ marginTop: space.s18 }}>
            만 14세 이상만 가입할 수 있어요
          </Text>
        </View>
      }
    >
      <View style={{ alignItems: 'center' }}>
        <View style={{ width: logoBox, height: logoBox, borderRadius: radius.logo, backgroundColor: colors.primary, alignItems: 'center', justifyContent: 'center' }}>
          <Emoji name="baby-chick" size={logoEmoji} label="더기" />
        </View>
        <Text size="display1" weight="heavy" accessibilityRole="header" style={{ marginTop: space.s28, letterSpacing: fontSize.display1 * -0.03 }}>
          덕분에
        </Text>
        <Text size="subtitle" color="sub" align="center" leading="relaxed" style={{ marginTop: space.s10 }}>
          {'매일 출석하고 펫 키우면\n포인트가 쌓여요'}
        </Text>
      </View>
    </FlowScaffold>
  );
}

function LoginButton({ label, background, color, border, logo, onPress, testID }: { label: string; background: ColorName; color: ColorName; border?: ColorName; logo: ReactNode; onPress: () => void; testID: string }) {
  return (
    <Tap
      onPress={onPress}
      accessibilityLabel={label}
      testID={testID}
      style={{ minHeight: size.buttonHeight, borderRadius: radius.button, backgroundColor: colors[background], borderWidth: border ? stroke.line : 0, borderColor: border ? colors[border] : undefined, flexDirection: 'row', alignItems: 'center', justifyContent: 'center', paddingHorizontal: space.s16 }}
    >
      <View style={{ width: brandLogoSize, height: brandLogoSize, alignItems: 'center', justifyContent: 'center' }}>{logo}</View>
      <Text size="subtitle" weight="bold" color={color} style={{ marginLeft: space.s8 }}>
        {label}
      </Text>
    </Tap>
  );
}
