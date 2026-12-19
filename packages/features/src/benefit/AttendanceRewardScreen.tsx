import { View } from 'react-native';
import { attendanceCycle, attendanceFood, attendanceGiftPoints, attendancePoints, isGiftDay, isSameDay, koreanDays, speciesInfo, daysToAttendanceGift } from '@dukbune/core';
import { AttendanceStamp, colors, DuckFootStamp, FlowScaffold, PetArt, PrimaryCta, radius, space, StampRow, Text } from '@dukbune/ui';
import { useClock } from '../app/api';
import { useNavigator } from '../app/navigation';
import { useAttendance, usePet } from '../app/server';

const dayStampSize = 40;
const artSize = 180;
const petArtSize = 132;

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
        <View style={{ width: artSize, height: artSize, borderRadius: radius.pill, backgroundColor: colors.primarySoft, alignItems: 'center', justifyContent: 'center' }}>
          <PetArt species={info.id} size={petArtSize} label={info.petName} />
        </View>
        <View style={{ flexDirection: 'row', alignItems: 'center', marginTop: space.s20 }}>
          <DuckFootStamp size={22} />
          <Text size="body" weight="bold" color="primaryStrong" style={{ marginLeft: space.s6 }}>
            {protectedToday ? `${day - 1}일 연속을 지켰어요. 오늘로 ${day}일째!` : `${day}일째 출석했어요`}
          </Text>
        </View>
        <Text size="display" weight="bold" accessibilityRole="header" style={{ marginTop: space.s8 }} testID="attendance-points">
          {`${gift ? attendancePoints + attendanceGiftPoints : attendancePoints}P 받았어요`}
        </Text>
        <Text size="body" color="sub" align="center" keepAll style={{ marginTop: space.s8 }}>
          {`${info.petName} 먹이도 ${attendanceFood}개 함께 들어왔어요`}
        </Text>

        <View style={{ alignSelf: 'stretch', marginTop: space.s32, paddingTop: space.s24, borderTopWidth: 1, borderTopColor: colors.line }}>
          <StampRow done={inCycle} total={attendanceCycle}>
            {Array.from({ length: attendanceCycle }, (_, i) => {
              const d = i + 1;
              return <AttendanceStamp key={d} size={dayStampSize} label={`${d}일`} state={d <= inCycle ? 'done' : d === attendanceCycle ? 'gift' : 'upcoming'} />;
            })}
          </StampRow>
          <Text weight="bold" align="center" style={{ marginTop: space.s16 }}>
            {gift ? `선물 상자에서 ${attendanceGiftPoints}P가 나왔어요` : left <= 0 ? '오늘 선물 상자를 열 수 있어요' : `${koreanDays(left)}만 더 오면 선물 상자를 열 수 있어요`}
          </Text>
        </View>
      </View>
    </FlowScaffold>
  );
}
