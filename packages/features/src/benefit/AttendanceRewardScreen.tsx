import { View } from 'react-native';
import { adLabel, attendanceCycle, attendanceFood, attendanceGiftPoints, attendancePoints, daysToAttendanceGift, isGiftDay, isSameDay, koreanDays, speciesInfo, type PetSpecies } from '@dukbune/core';
import { AttendanceStamp, DuckFootStamp, FlowScaffold, PetArt, PopIn, SmallPrimaryButton, StampRow, Text, TextLink, colors, radius, showToast, space } from '@dukbune/ui';
import { useClock } from '../app/api';
import { useHapticOnShow, useRewardHaptic } from '../app/haptics';
import { routes, useNavigator } from '../app/navigation';
import { useAttendance, usePet, useSamplePost } from '../app/server';
import { FeedNowCta, useAskReview } from '../rewards/RewardParts';
import { useSample, useSampleStore } from '../sample/store';

/** 오늘 도장이 튀어나오기까지 */
const popDelay = 250;
const badgeStampSize = 22;
const petBoxWidth = 170;
const petBoxHeight = 150;
const petFaceSize = 132;

const dayStampSize = 40;
/** 이만큼 연속으로 온 날 리뷰를 물을 수 있다 */
const reviewStreakDay = 14;

/** 출석 결과. Flutter: rewards/presentation/attendance_reward_screen.dart */
export function AttendanceRewardScreen() {
  const nav = useNavigator();
  const haptic = useRewardHaptic();
  useHapticOnShow();
  const post = useSamplePost();
  const now = useClock()();
  const store = useSampleStore();
  const review = useAskReview();
  const { state, data } = useAttendance();
  const pet = usePet();
  const info = speciesInfo((pet.data?.species ?? 'dog') as PetSpecies);
  const doubled = useSample((s) => s.giftDoubled);
  const day = state.streak;
  const giftToday = isGiftDay(state);
  const gift = doubled ? attendanceGiftPoints * 2 : attendanceGiftPoints;
  const protectedToday = !!data?.lastProtectedOn && isSameDay(data.lastProtectedOn, now);
  // 7일 주기 안에서 오늘이 몇 번째 칸인지
  const inCycle = day === 0 ? 0 : ((day - 1) % attendanceCycle) + 1;
  const left = daysToAttendanceGift(state);

  const close = () => (day === reviewStreakDay ? review.ask(nav.back) : nav.back());
  // 2배 받기는 서버에 없는 규칙이라 예시(가짜 API)에서만
  const double = async () => {
    await post?.(attendanceGiftPoints, 'attendance', '선물 상자 2배');
    store.setState({ giftDoubled: true });
    haptic();
    showToast('상자 포인트를 2배로 받았어요');
  };

  return (
    <FlowScaffold
      leading="close"
      onLeading={close}
      bottom={
        <View>
          <FeedNowCta />
          <View style={{ height: space.s4 }} />
          <TextLink label="보상 확률 보기" onPress={() => nav.push(routes.odds)} />
        </View>
      }
    >
      <View style={{ paddingHorizontal: space.s20, paddingTop: space.s60, alignItems: 'center' }}>
        <View style={{ flexDirection: 'row', alignItems: 'center' }}>
          <View style={{ transform: [{ rotate: '-10deg' }], marginRight: space.s6 }}>
            <DuckFootStamp size={badgeStampSize} />
          </View>
          <Text size="bodyLarge" weight="bold" color="primaryStrong" keepAll style={{ flexShrink: 1 }}>
            {protectedToday ? `${day - 1}일 연속을 지켰어요. 오늘로 ${day}일째!` : `${day}일째 출석했어요`}
          </Text>
        </View>
        <Text size="display2" weight="heavy" leading="tight" accessibilityRole="header" style={{ marginTop: space.s16 }} testID="attendance-points">
          {`${giftToday ? attendancePoints + gift : attendancePoints}P 받았어요`}
        </Text>
        <Text size="bodyLarge" color="sub" align="center" keepAll style={{ marginTop: space.s8, marginBottom: space.s36 }}>
          {`${info.petName} 먹이도 ${attendanceFood}개 함께 들어왔어요`}
        </Text>
        <StampRow done={inCycle} total={attendanceCycle}>
          <View style={{ flexDirection: 'row', justifyContent: 'center', gap: space.s8, alignSelf: 'stretch' }}>
            {Array.from({ length: attendanceCycle }, (_, i) => {
              const d = i + 1;
              const stamp = <AttendanceStamp size={dayStampSize} label={`${d}일`} state={d === attendanceCycle ? 'gift' : d <= inCycle ? 'done' : 'upcoming'} />;
              return <View key={d}>{d === inCycle ? <PopIn delay={popDelay}>{stamp}</PopIn> : stamp}</View>;
            })}
          </View>
        </StampRow>
        <Text weight="semibold" align="center" keepAll style={{ marginTop: space.s14 }}>
          {giftToday ? `선물 상자에서 ${gift}P가 나왔어요` : left <= 0 ? '오늘 선물 상자를 열 수 있어요' : `${koreanDays(left)}만 더 오면 선물 상자를 열 수 있어요`}
        </Text>
        {giftToday && !doubled && post ? (
          <View style={{ marginTop: space.s12 }}>
            <SmallPrimaryButton label={adLabel('상자 2배 받기')} onPress={() => void double()} />
          </View>
        ) : null}
        <View style={{ width: petBoxWidth, height: petBoxHeight, marginTop: space.s40, borderRadius: radius.cardLg, backgroundColor: colors.primarySoft, alignItems: 'center', justifyContent: 'center' }}>
          <PetArt species={info.id} variant="face" size={petFaceSize} label={info.petName} />
        </View>
      </View>
      {review.sheet}
    </FlowScaffold>
  );
}
