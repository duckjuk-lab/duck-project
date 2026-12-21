/**
 * 오픈소스 라이선스 (설정 → 오픈소스 라이선스). 앱에 실제로 들어가는 라이브러리만 적는다.
 * 라이브러리를 더하거나 올리면 이 목록도 고친다. toss: 미니앱에만, app: 독립 앱에만 들어가는 것.
 */
export interface OpenSourceLicense {
  name: string;
  license: 'MIT' | 'Apache-2.0';
  url: string;
  channel?: 'toss' | 'app';
}

export const openSourceLicenses: readonly OpenSourceLicense[] = [
  { name: 'React', license: 'MIT', url: 'https://github.com/facebook/react' },
  { name: 'React Native', license: 'MIT', url: 'https://github.com/facebook/react-native' },
  { name: 'TanStack Query', license: 'MIT', url: 'https://github.com/TanStack/query' },
  { name: 'Zustand', license: 'MIT', url: 'https://github.com/pmndrs/zustand' },
  { name: 'Supabase JS', license: 'MIT', url: 'https://github.com/supabase/supabase-js' },
  { name: 'react-native-svg', license: 'MIT', url: 'https://github.com/software-mansion/react-native-svg' },
  { name: 'react-native-safe-area-context', license: 'MIT', url: 'https://github.com/AppAndFlow/react-native-safe-area-context' },
  { name: 'Fluent Emoji', license: 'MIT', url: 'https://github.com/microsoft/fluentui-emoji' },
  { name: 'Granite', license: 'Apache-2.0', url: 'https://github.com/toss/granite', channel: 'toss' },
  { name: 'Apps in Toss Framework', license: 'Apache-2.0', url: 'https://developers-apps-in-toss.toss.im', channel: 'toss' },
];

export function licensesFor(channel: 'toss' | 'app'): OpenSourceLicense[] {
  return openSourceLicenses.filter((l) => !l.channel || l.channel === channel);
}

/** 라이선스 이름마다 한 줄 설명 */
export const licenseSummary: Record<OpenSourceLicense['license'], string> = {
  MIT: 'MIT 라이선스: 저작권 표시와 이 허락 문구를 남기면 누구나 자유롭게 쓰고 고치고 나눌 수 있어요.',
  'Apache-2.0': 'Apache 2.0 라이선스: 저작권·라이선스 표시를 남기고 고친 부분을 알리면 자유롭게 쓰고 나눌 수 있어요.',
};
