import { fireEvent, screen } from '@testing-library/react-native';

/** 홈 간식 카드의 출석하기 버튼을 누른다 */
export async function pressAttend() {
  fireEvent.press(await screen.findByTestId('attend'));
}
