import { useState } from 'react';
import { View } from 'react-native';
import { allAgreed, termsItems, termsStep } from '@dukbune/core';
import { colors, FlowHeader, FlowScaffold, Icon, PrimaryCta, radius, space, SquareCheck, Tap, Text, TitleSub } from '@dukbune/ui';
import { useClock } from '../app/api';
import { routes, useNavigator } from '../app/navigation';
import { BirthYearSheet } from './BirthYearSheet';
import { OnboardingTitle } from './parts';
import { useOnboarding } from './store';

const allRowHeight = 72;
const rowPadY = 13;

/**
 * 약관 동의 (온보딩 첫 화면). 만 14세 확인은 출생연도로만 채운다.
 * 아래 버튼이 남은 일을 알려 준다. 출생연도만 남았으면 버튼에서 바로 고른다.
 * 모두 동의를 눌러도 시트를 바로 띄우지 않는다: 선택 항목까지 켜진 것을 보고 끌 수 있어야 한다.
 * '보기'는 약관 및 정책 화면을 연다. 약관 전문은 확정되면 그 화면에 넣는다 (Flutter 도 자리만 있다).
 */
export function TermsScreen() {
  const nav = useNavigator();
  const clock = useClock();
  const s = useOnboarding();
  const [picking, setPicking] = useState(false);
  const step = termsStep(s.agreed, s.birthYear);
  const cta = {
    terms: { label: '필수 항목에 동의해 주세요', onPress: null },
    birthYear: { label: '출생연도 고르기', onPress: () => setPicking(true) },
    tooYoung: { label: '다음', onPress: null },
    ready: { label: '다음', onPress: () => nav.push(routes.guardian) },
  }[step];

  return (
    <FlowScaffold
      header={<FlowHeader leading="none" />}
      bottom={<PrimaryCta label={cta.label} testID="terms-next" onPress={cta.onPress} />}
    >
      <View style={{ paddingHorizontal: space.s20, paddingTop: space.s16 }}>
        <OnboardingTitle title={'덕분에를 시작하려면\n동의가 필요해요'} />
        <Tap
          onPress={s.toggleAllTerms}
          accessibilityRole="checkbox"
          accessibilityLabel="모두 동의, 선택 항목도 함께 동의해요"
          selected={allAgreed(s.agreed)}
          style={{ marginTop: space.s28, minHeight: allRowHeight, paddingVertical: space.s12, borderRadius: radius.tile, backgroundColor: colors.bg, paddingHorizontal: space.s16, flexDirection: 'row', alignItems: 'center' }}
        >
          <SquareCheck checked={allAgreed(s.agreed)} />
          <View style={{ marginLeft: space.s12, flex: 1 }}>
            <TitleSub title="모두 동의" sub="선택 항목도 함께 동의해요" titleSize="subtitle" />
          </View>
        </Tap>

        <View style={{ marginTop: space.s8, paddingHorizontal: space.s12 }}>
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
                  <Text size="body" weight="bold" color={t.required ? 'primaryStrong' : 'sub'} style={{ marginLeft: space.s12 }}>
                    {t.required ? '필수' : '선택'}
                  </Text>
                  <Text size="body" keepAll style={{ marginLeft: space.s6, flex: 1 }}>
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

        {/* 동의가 아니라 입력이라 체크 대신 고른 값을 보여 준다 */}
        <View style={{ marginTop: space.s20, marginHorizontal: space.s16, borderTopWidth: 1, borderTopColor: colors.line }}>
          <Tap
            onPress={() => setPicking(true)}
            accessibilityLabel={s.birthYear === null ? '필수, 출생연도 고르기' : `필수, ${s.birthYear}년생, 바꾸기`}
            style={{ paddingVertical: space.s16, flexDirection: 'row', alignItems: 'center' }}
          >
            <View style={{ flex: 1 }}>
              <TitleSub title="출생연도" sub="만 14세부터 가입할 수 있어요" />
            </View>
            <Text size="body" weight={s.birthYear === null ? 'regular' : 'bold'} color={step === 'tooYoung' ? 'danger' : s.birthYear === null ? 'sub' : 'ink'} style={{ marginRight: space.s4 }}>
              {s.birthYear === null ? '고르기' : `${s.birthYear}년생`}
            </Text>
            <Icon name="chevronRight" size="sm" color="chevron" />
          </Tap>
          {step === 'tooYoung' ? (
            <Text size="label" color="danger" accessibilityLiveRegion="polite">
              아직 가입할 수 없는 나이예요
            </Text>
          ) : null}
        </View>
      </View>
      <BirthYearSheet
        visible={picking}
        selected={s.birthYear}
        onClose={() => setPicking(false)}
        onPick={(year) => {
          s.setBirthYear(year, clock());
          setPicking(false);
        }}
      />
    </FlowScaffold>
  );
}
