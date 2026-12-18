/**
 * 펫 소식 (확정안 부록 "펫 문구 초안" 60개 중 일상 40 + 상황 20). Flutter: features/pet/application/pet_lines.dart
 * 펫이 직접 말하는 해요체, 끝에 종별 끝맺음(멍! 냥 꽥!)을 붙인다. 초안이라 확정되면 여기만 바꾼다.
 * 같은 날 같은 문구는 다시 안 나오고, 상황 문구가 맞으면 일상 문구보다 먼저. 지금 문구가 맞는 동안은 바꾸지 않는다.
 */
import { daysTogether } from './day';
import { mealAt, meals, type Meal } from './meal';
import { petGrowth } from './pet';
import { petGrowFood, petStages } from './rewards';
import { hungerAt, speciesInfo, type PetSpecies } from './species';

/** 성장 단계별 일상 (단계마다 8개) */
export const petDailyLines: readonly (readonly string[])[] = [
  ['세상이 다 신기해요', '오늘 처음으로 혼자 걸었어요', '잠이 너무 많아요', '작은 소리에도 깜짝 놀랐어요', '포근한 담요를 찾았어요', '하품하다가 잠들 뻔했어요', '먹이 냄새만 맡아도 신나요', '이름을 불러 주면 좋아요'],
  ['방 구석구석 탐험 중이에요', '공을 굴려 봤는데 재밌어요', '이가 간질간질해요', '오늘은 조금 더 높이 뛰었어요', '창밖으로 새가 지나갔어요', '장난치다가 쿠션을 넘어뜨렸어요', '새로운 냄새를 발견했어요', '혼자서도 잘 놀 수 있어요'],
  ['오늘은 숨바꼭질하고 싶어요', '친구가 생기면 좋겠어요', '산책 가는 상상을 했어요', '새 장난감이 갖고 싶어요', '어제보다 키가 큰 것 같아요', '낮잠 자리를 바꿔 봤어요', '노래를 들으면 몸이 들썩여요', '오늘 하루도 기대돼요'],
  ['혼자 생각하는 시간이 좋아요', '거울 속 제가 좀 멋있어졌어요', '오늘은 조금 늦잠 자고 싶어요', '바람 냄새가 달라졌어요', '새로운 걸 배워 보고 싶어요', '같이 있어 주는 게 제일 좋아요', '오늘은 기분이 좀 들떠요', '다 크면 뭐가 될까요?'],
  ['이제 다 컸어요, 든든하죠?', '그동안 챙겨 줘서 고마워요', '창가에서 햇볕 쬐는 게 좋아요', '오늘은 느긋하게 쉬고 싶어요', '처음 만난 날이 생각나요', '같이 보낸 날을 세어 봤어요', '조금만 더 크면 선물을 드릴게요', '오늘도 곁에 있어 줘서 좋아요'],
];

export interface PetNewsInput {
  now: Date;
  species: PetSpecies;
  totalFed: number;
  fedToday: number;
  adoptedAt: Date;
  lastFedAt: Date | null;
  mealsToday: ReadonlySet<Meal>;
  /** 연속 출석 일수 */
  streak: number;
  /** 오늘 할 일 끝낸 칸 (0~4) */
  tasksDone: number;
  /** 오늘 상자를 열었는지 */
  boxOpened: boolean;
}

/** 2026-01-01 부터 센 날짜 (날마다 바뀌고 하루 안에서는 같다) */
function dayIndex(now: Date): number {
  const d = new Date(now.getFullYear(), now.getMonth(), now.getDate()).getTime();
  return Math.round((d - new Date(2026, 0, 1).getTime()) / 86_400_000);
}

/** 지금 맞는 펫 소식 후보, 보여 줄 순서대로 (끝맺음 붙임). 상황 문구(맞는 것만) 다음에 단계별 일상 8개 */
export function petNewsCandidates(p: PetNewsInput): string[] {
  const { now } = p;
  const growth = petGrowth(p.totalFed);
  const stageAtDayStart = petGrowth(Math.max(0, p.totalFed - p.fedToday)).stage;
  const hunger = hungerAt(p.lastFedAt, now);
  const meal = mealAt(now);
  const weekend = now.getDay() === 0 || now.getDay() === 6;
  const lunchStart = meals.find((m) => m.id === 'lunch')?.startHour ?? 11;

  const situations: string[] = [];
  const add = (cond: boolean, line: string) => {
    if (cond) situations.push(line);
  };
  add(growth.stage > stageAtDayStart, '저 한 단계 컸어요!');
  add(daysTogether(p.adoptedAt, now) === 100, '함께한 지 100일이에요');
  add(p.streak === 30, '한 달이나 함께했어요');
  add(p.streak === 7, '일주일 내내 와 줬네요');
  add(hunger === 'waiting', '오래 기다렸어요. 보고 싶었어요');
  add(p.boxOpened, '상자 선물 고마워요');
  add(p.tasksDone === 3, '오늘 상자까지 한 칸 남았어요');
  add(!growth.grown && p.totalFed >= petGrowFood - 100, '곧 선물을 드릴 수 있어요');
  add(!growth.grown && growth.stage < petStages && growth.foodToNextStage <= 50, '조금만 더 먹으면 클 것 같아요');
  add(meal?.id === 'breakfast' && !p.mealsToday.has('breakfast'), '지금 아침밥 시간이에요');
  add(now.getHours() === lunchStart - 1, '곧 점심시간이에요');
  add(meal?.id === 'dinner' && !p.mealsToday.has('dinner'), '저녁밥 기다리고 있어요');
  add(now.getHours() >= 21, '졸려요, 내일 봐요');
  add(now.getHours() < 6, '이 시간엔 자고 있었어요');
  add(hunger === 'hungry', '배가 꼬르륵거려요');
  add(p.tasksDone === 0, '오늘은 뭐 하고 놀까요?');
  add(weekend, '주말이라 느긋해요');
  add(hunger === 'peckish', '슬슬 출출해요');
  add(hunger === 'full', '배가 빵빵해요');

  const daily = petDailyLines[growth.stage - 1] ?? petDailyLines[0]!;
  const start = dayIndex(now) % daily.length;
  const cry = speciesInfo(p.species).cry;
  return [...situations.map((s) => `${s} ${cry}`), ...daily.map((_, i) => `${daily[(start + i) % daily.length]} ${cry}`)];
}

/** 오늘 보여 준 펫 소식 (기기 안에만, 자정이 지나면 새로 센다) */
export interface PetNewsLog {
  /** YYYY-MM-DD */
  day: string | null;
  current: string | null;
  shown: readonly string[];
}

export const emptyPetNewsLog: PetNewsLog = { day: null, current: null, shown: [] };

function dayKey(now: Date): string {
  return `${now.getFullYear()}-${String(now.getMonth() + 1).padStart(2, '0')}-${String(now.getDate()).padStart(2, '0')}`;
}

/** 후보 중 보여 줄 한 줄. 지금 문구가 아직 맞으면 그대로(자꾸 바뀌지 않게), 아니면 오늘 아직 안 보여 준 첫 번째 */
export function pickPetNews(candidates: readonly string[], log: PetNewsLog, now: Date): string {
  const today = log.day === dayKey(now);
  if (today && log.current && candidates.includes(log.current)) return log.current;
  const shown = today ? log.shown : [];
  return candidates.find((c) => !shown.includes(c)) ?? candidates[0] ?? '';
}

/** 보여 준 문구를 적는다 */
export function recordPetNews(log: PetNewsLog, line: string, now: Date): PetNewsLog {
  const today = log.day === dayKey(now);
  if (today && log.current === line) return log;
  const shown = today ? log.shown : [];
  return { day: dayKey(now), current: line, shown: shown.includes(line) ? shown : [...shown, line] };
}
