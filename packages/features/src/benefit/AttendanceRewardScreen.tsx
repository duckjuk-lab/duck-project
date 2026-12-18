import { View } from 'react-native';
import { attendanceCycle, attendanceFood, attendanceGiftPoints, attendancePoints, isGiftDay, isSameDay, koreanDays, speciesInfo, daysToAttendanceGift } from '@dukbune/core';
import { AttendanceStamp, colors, DuckFootStamp, Emoji, FlowScaffold, isEmojiName, PrimaryCta, radius, space, Text } from '@dukbune/ui';
import { useClock } from '../app/api';
import { useNavigator } from '../app/navigation';
import { useAttendance, usePet } from '../app/server';

const dayStampSize = 40;
const petEmojiSize = 132;

/**
 * 출석 보상 화면. 포인트·먹이는 서버(check_in)가 이미 줬고, 이 화면은 결과만 보여 준다.
 * Flutter: rewards/presentation/attendance_reward_screen.dart
 * 빠진 것: 이번 달 출석 꾸미기 선물(2차), 상자 2배 받기·확률 보기(광고 포인트 정책 결정 뒤)
 */
export function AttendanceRewardScreen() {
  const nav = useNavigator();
  const clock = useClock();
  const { state, data } = useAttendance();
  const pet = usePet();
  const info = speciesInfo((pet.data?.species as 'dog' | 'cat' | 'duck' | undefined) ?? 'dog');
  const day = state.streak;
  const gift = isGiftDay(state);
  const protectedToday = !!data?.lastProtectedOn && isSameDay(data.lastProtectedOn, clock());
  // 7일 주기 안에서 오늘이 몇 번째 칸인지
  const inCycle = day === 0 ? 0 : ((day - 1) % attendanceCycle) + 1;
  const left = daysToAttendanceGift(state);

  return (
    <FlowScaffold leading="close" onLeading={() => nav.back()} bottom={<PrimaryCta label="확인" testID="attendance-done" onPress={() => nav.back()} />}>
      <View style={{ paddingHorizontal: space.s20, alignItems: 'center' }}>
        <View style={{ width: 170, height: 150, borderRadius: radius.art, backgroundColor: colors.primaryTint, alignItems: 'center', justifyContent: 'center' }}>
          {isEmojiName(info.body) ? <Emoji name={info.body} size={petEmojiSize} label={info.petName} /> : null}
        </View>
        <View style={{ flexDirection: 'row', alignItems: 'center', marginTop: space.s20 }}>
          <DuckFootStamp size={22} />
          <Text size="bodyLarge" weight="bold" color="primaryStrong" style={{ marginLeft: space.s6 }}>
            {protectedToday ? `${day - 1}일 연속을 지켰어요. 오늘로 ${day}일째!` : `${day}일째 출석했어요`}
          </Text>
        </View>
        <Text size="display2" weight="heavy" style={{ marginTop: space.s8 }} testID="attendance-points">
          {`${gift ? attendancePoints + attendanceGiftPoints : attendancePoints}P 받았어요`}
        </Text>
        <Text size="bodyLarge" color="sub" style={{ marginTop: space.s8 }}>
          {`${info.petName} 먹이도 ${attendanceFood}개 함께 들어왔어요`}
        </Text>

        <View style={{ alignSelf: 'stretch', marginTop: space.s32, padding: space.s20, borderRadius: radius.cardLg, backgroundColor: colors.bg }}>
          <View style={{ flexDirection: 'row', justifyContent: 'space-between' }}>
            {Array.from({ length: attendanceCycle }, (_, i) => {
              const d = i + 1;
              return <AttendanceStamp key={d} size={dayStampSize} label={`${d}일`} state={d <= inCycle ? 'done' : d === attendanceCycle ? 'gift' : 'upcoming'} />;
            })}
          </View>
          <Text weight="bold" align="center" style={{ marginTop: space.s16 }}>
            {gift ? `선물 상자에서 ${attendanceGiftPoints}P가 나왔어요` : left <= 0 ? '오늘 선물 상자를 열 수 있어요' : `${koreanDays(left)}만 더 오면 선물 상자를 열 수 있어요`}
          </Text>
        </View>
      </View>
    </FlowScaffold>
  );
}
