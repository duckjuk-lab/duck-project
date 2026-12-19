import { fireEvent, screen, waitFor } from '@testing-library/react-native';

/** 홈의 오늘 할 일에서 출석 줄을 누른다. 출석 기록을 받기 전에는 눌리지 않아 기다린다 */
export async function pressAttend() {
  await waitFor(() => expect(screen.getByTestId('today-task-attend')).toHaveProp('accessibilityRole', 'button'));
  fireEvent.press(screen.getByTestId('today-task-attend'));
}
