import React from 'react';
import { act, render, screen } from '@testing-library/react-native';
import { AccessibilityInfo } from 'react-native';
import { CountUp, FlashText, FloatUp, PopIn, RiseIn, Text } from '@dukbune/ui';

const pass = (ms: number) => act(() => void jest.advanceTimersByTime(ms));

describe('움직임 부품 (Flutter feedback.dart 와 같은 동작)', () => {
  beforeEach(() => jest.useFakeTimers());
  afterEach(() => {
    jest.useRealTimers();
    jest.restoreAllMocks();
  });

  it('CountUp 은 처음 값은 바로, 바뀐 값은 이전 값에서 올라간다', () => {
    const ui = (value: number) => <CountUp value={value}>{(n) => <Text testID="n">{String(n)}</Text>}</CountUp>;
    const shown = () => Number(screen.getByTestId('n').props.children);
    const { rerender } = render(ui(100));
    pass(0);
    expect(shown()).toBe(100);
    rerender(ui(200));
    pass(300);
    expect(shown()).toBeGreaterThan(100);
    expect(shown()).toBeLessThan(200);
    pass(700);
    expect(shown()).toBe(200);
  });

  it('CountUp 에 begin 을 주면 그 값부터 올라간다', () => {
    render(
      <CountUp value={50} begin={0}>
        {(n) => <Text testID="n">{String(n)}</Text>}
      </CountUp>,
    );
    expect(screen.getByTestId('n').props.children).toBe('0');
    pass(1000);
    expect(screen.getByTestId('n').props.children).toBe('50');
  });

  it('FlashText 는 trigger 가 바뀌면 1.6초 보여 주고 돌아온다', () => {
    const ui = (trigger: number) => <FlashText trigger={trigger} normal="배불러요" flash="냠냠!" />;
    const { rerender } = render(ui(0));
    expect(screen.queryByText('배불러요')).toBeTruthy();
    rerender(ui(1));
    expect(screen.queryByText('냠냠!')).toBeTruthy();
    pass(1700);
    expect(screen.queryByText('배불러요')).toBeTruthy();
  });

  it('FloatUp 은 누르기 전에는 그리지 않는다', () => {
    const ui = (trigger: number) => (
      <FloatUp trigger={trigger}>
        <Text>하트</Text>
      </FloatUp>
    );
    const { rerender } = render(ui(0));
    expect(screen.queryByText('하트')).toBeNull();
    rerender(ui(1));
    expect(screen.queryByText('하트')).toBeTruthy();
  });

  it('움직임 줄이기를 켜면 바로 다 나타난 모습이다', async () => {
    jest.spyOn(AccessibilityInfo, 'isReduceMotionEnabled').mockResolvedValue(true);
    const ui = (
      <>
        <PopIn>
          <Text>상자</Text>
        </PopIn>
        <RiseIn>
          <Text>카드</Text>
        </RiseIn>
      </>
    );
    // 설정은 처음 한 번 늦게 읽힌다. 그 뒤에 뜨는 부품은 처음부터 움직이지 않는다
    const first = render(ui);
    await act(async () => void (await Promise.resolve()));
    first.unmount();
    render(ui);
    for (const label of ['상자', '카드']) {
      let node = screen.getByText(label).parent;
      while (node && !JSON.stringify(node.props.style ?? null)?.includes('opacity')) node = node.parent;
      expect(JSON.stringify(node!.props.style)).toContain('"opacity":1');
    }
  });
});
