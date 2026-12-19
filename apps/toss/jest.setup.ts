import { setup } from '@granite-js/react-native/jest';

setup({ rootDir: __filename });

// 낱말 줄바꿈용 보이지 않는 문자(U+2060)를 빼서 테스트가 화면에 보이는 글자로 찾게 한다. keepAll 은 core 테스트가 따로 본다
jest.mock('@dukbune/core', () => ({ ...jest.requireActual('@dukbune/core'), keepAll: (text: string) => text }));
