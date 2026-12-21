import { useState } from 'react';
import { View } from 'react-native';
import { agreeAgeByBirthYear, allAgreed, requiredAgreed, termsItems } from '@dukbune/core';
import { FlowScaffold, PrimaryCta, SquareCheck, Tap, Text, TextLink, TitleSub, colors, radius, showToast, space } from '@dukbune/ui';
import { useClock } from '../app/api';
import { routes, useNavigator } from '../app/navigation';
import { useOpenTerms } from '../settings/TermsListScreen';
import { BirthYearSheet } from './BirthYearSheet';
import { OnboardingTitle } from './parts';
import { useOnboarding } from './store';

const allRowHeight = 60;
const rowPadY = 13;

/**
 * 약관 동의. Flutter: onboarding/presentation/terms_screen.dart
 * 화면 모양은 Flutter 그대로. 출생연도는 다음을 누를 때 한 번 묻는다 (만 14세 확인 기록, 확정안 3-14).
 */
export function TermsScreen() {
  const nav = useNavigator();
  const clock = useClock();
  const openTerms = useOpenTerms();
  const s = useOnboarding();
  const [picking, setPicking] = useState(false);
  const ready = requiredAgreed(s.agreed);

  // 나이 항목을 손으로 다시 켜도, 고른 출생연도가 만 14세 이상이어야 넘어간다
  const oldEnough = s.birthYear !== null && agreeAgeByBirthYear(new Set(), s.birthYear, clock()).has('age');
  const next = () => (oldEnough ? nav.push(routes.guardian) : setPicking(true));
  const pickYear = (year: number) => {
    s.setBirthYear(year, clock());
    setPicking(false);
    if (requiredAgreed(useOnboarding.getState().agreed)) nav.push(routes.guardian);
    else showToast('아직 가입할 수 없는 나이예요');
  };

  return (
    <FlowScaffold onLeading={nav.back} bottom={<PrimaryCta label="다음" testID="terms-next" onPress={ready ? next : null} />}>
      <View style={{ paddingHorizontal: space.s20, paddingTop: space.s16 }}>
        <OnboardingTitle title={'덕분에를 시작하려면\n동의가 필요해요'} />
        <Tap
          onPress={s.toggleAllTerms}
          accessibilityRole="checkbox"
          accessibilityLabel="모두 동의, 선택 항목도 함께 동의해요"
          checked={allAgreed(s.agreed)}
          testID="terms-all"
          style={{ marginTop: space.s28, marginBottom: space.s8, minHeight: allRowHeight, borderRadius: radius.tile, backgroundColor: colors.bg, paddingVertical: space.s10, paddingHorizontal: space.s16, flexDirection: 'row', alignItems: 'center' }}
        >
          <SquareCheck checked={allAgreed(s.agreed)} />
          <View style={{ marginLeft: space.s12, flex: 1 }}>
            <TitleSub title="모두 동의" sub="선택 항목도 함께 동의해요" titleSize="subtitle" titleWeight="heavy" />
          </View>
        </Tap>
        {termsItems.map((t) => (
          <View key={t.id} style={{ flexDirection: 'row', alignItems: 'center', paddingHorizontal: space.s12 }}>
            <Tap
              onPress={() => s.toggle(t.id)}
              accessibilityRole="checkbox"
              accessibilityLabel={`${t.required ? '필수' : '선택'}, ${t.label}`}
              checked={s.agreed.has(t.id)}
              testID={`terms-${t.id}`}
              style={{ flex: 1, paddingVertical: rowPadY, paddingHorizontal: space.s4, flexDirection: 'row', alignItems: 'center' }}
            >
              <SquareCheck checked={s.agreed.has(t.id)} />
              <Text size="bodyLarge" weight="bold" color={t.required ? 'primaryStrong' : 'sub'} style={{ marginLeft: space.s12 }}>
                {t.required ? '필수' : '선택'}
              </Text>
              <Text size="bodyLarge" keepAll style={{ marginLeft: space.s6, flex: 1 }}>
                {t.label}
              </Text>
            </Tap>
            {t.hasDetail ? <TextLink label="보기" accessibilityLabel={`${t.label} 보기`} onPress={() => openTerms(t.id)} /> : null}
          </View>
        ))}
        <Text size="caption" color="sub" leading="normal" keepAll style={{ paddingHorizontal: space.s16, paddingTop: space.s12 }}>
          선택 항목은 동의하지 않아도 모든 기능을 쓸 수 있어요.
        </Text>
      </View>
      <BirthYearSheet visible={picking} selected={s.birthYear} onClose={() => setPicking(false)} onPick={pickYear} />
    </FlowScaffold>
  );
}
