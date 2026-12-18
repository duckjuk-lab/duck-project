import { useState } from 'react';
import { View } from 'react-native';
import { requiredAgreed, termsItems } from '@dukbune/core';
import { colors, FlowHeader, FlowScaffold, PrimaryCta, radius, space, SquareCheck, Tap, Text } from '@dukbune/ui';
import { useClock } from '../app/api';
import { routes, useNavigator } from '../app/navigation';
import { BirthYearSheet } from './BirthYearSheet';
import { OnboardingTitle } from './parts';
import { useOnboarding } from './store';

const allRowHeight = 60;
const rowPadY = 13;

/**
 * 약관 동의 (온보딩 첫 화면). 만 14세 확인은 출생연도로만 채운다.
 * '보기'는 약관 및 정책 화면을 연다. 약관 전문은 확정되면 그 화면에 넣는다 (Flutter 도 자리만 있다).
 */
export function TermsScreen() {
  const nav = useNavigator();
  const clock = useClock();
  const s = useOnboarding();
  const [picking, setPicking] = useState(false);
  const ageOk = s.agreed.has('age');

  return (
    <FlowScaffold
      header={<FlowHeader leading="none" />}
      bottom={<PrimaryCta label="다음" testID="terms-next" onPress={requiredAgreed(s.agreed) ? () => nav.push(routes.guardian) : null} />}
    >
      <View style={{ paddingHorizontal: space.s20, paddingTop: space.s16 }}>
        <OnboardingTitle title={'덕분에를 시작하려면\n동의가 필요해요'} />
        <Tap
          onPress={s.toggleAllRequired}
          accessibilityRole="checkbox"
          accessibilityLabel="필수 항목 모두 동의"
          selected={requiredAgreed(s.agreed)}
          style={{ marginTop: space.s28, height: allRowHeight, borderRadius: radius.tile, backgroundColor: colors.bg, paddingHorizontal: space.s16, flexDirection: 'row', alignItems: 'center' }}
        >
          <SquareCheck checked={requiredAgreed(s.agreed)} />
          <Text size="subtitle" weight="heavy" style={{ marginLeft: space.s12 }}>
            필수 항목 모두 동의
          </Text>
        </Tap>

        <View style={{ marginTop: space.s8, paddingHorizontal: space.s12 }}>
          <Tap
            onPress={() => setPicking(true)}
            accessibilityLabel={s.birthYear === null ? '필수, 출생연도 고르기' : `필수, ${s.birthYear}년생`}
            style={{ paddingVertical: rowPadY, paddingHorizontal: space.s4, flexDirection: 'row', alignItems: 'center' }}
          >
            <SquareCheck checked={ageOk} />
            <Text size="bodyLarge" weight="bold" color="primaryStrong" style={{ marginLeft: space.s12 }}>
              필수
            </Text>
            <Text size="bodyLarge" style={{ marginLeft: space.s6, flex: 1 }}>
              {s.birthYear === null ? '출생연도 고르기 (만 14세 이상)' : `${s.birthYear}년생`}
            </Text>
          </Tap>
          {s.birthYear !== null && !ageOk ? (
            <Text size="label" color="danger" style={{ marginLeft: space.s4, marginBottom: space.s8 }}>
              만 14세부터 가입할 수 있어요
            </Text>
          ) : null}

          {termsItems
            .filter((t) => t.id !== 'age')
            .map((t) => (
              <View key={t.id} style={{ flexDirection: 'row', alignItems: 'center' }}>
              <Tap
                onPress={() => s.toggle(t.id)}
                accessibilityRole="checkbox"
                accessibilityLabel={`${t.required ? '필수' : '선택'}, ${t.label}`}
                selected={s.agreed.has(t.id)}
                style={{ flex: 1, paddingVertical: rowPadY, paddingHorizontal: space.s4, flexDirection: 'row', alignItems: 'center' }}
              >
                <SquareCheck checked={s.agreed.has(t.id)} />
                <Text size="bodyLarge" weight="bold" color={t.required ? 'primaryStrong' : 'sub'} style={{ marginLeft: space.s12 }}>
                  {t.required ? '필수' : '선택'}
                </Text>
                <Text size="bodyLarge" style={{ marginLeft: space.s6, flex: 1 }}>
                  {t.label}
                </Text>
              </Tap>
              {t.hasDetail ? (
                <Tap onPress={() => nav.push(routes.terms)} accessibilityLabel={`${t.label} 보기`} hitSlop={12} style={{ paddingHorizontal: space.s8, paddingVertical: space.s8 }}>
                  <Text size="label" color="sub" style={{ textDecorationLine: 'underline' }}>
                    보기
                  </Text>
                </Tap>
              ) : null}
              </View>
            ))}
        </View>

        <Text size="caption" color="sub" leading="normal" style={{ paddingHorizontal: space.s16, paddingTop: space.s12 }}>
          선택 항목은 동의하지 않아도 모든 기능을 쓸 수 있어요.
        </Text>
      </View>
      <BirthYearSheet
        visible={picking}
        onClose={() => setPicking(false)}
        onPick={(year) => {
          s.setBirthYear(year, clock());
          setPicking(false);
        }}
      />
    </FlowScaffold>
  );
}
