// @ts-check
import js from '@eslint/js';
import globals from 'globals';
import tseslint from 'typescript-eslint';

/**
 * 공통 패키지(packages/*)는 플랫폼을 모른다.
 * 토스·광고·푸시 SDK 는 apps/<앱>/src/adapters 에서만 import 한다.
 */
const platformSdks = [
  '@apps-in-toss/*',
  '@granite-js/*',
  '@toss/*',
  '@react-native-firebase/*',
  'react-native-google-mobile-ads',
  'react-native-mmkv',
  '@react-navigation/*',
];

export default tseslint.config(
  {
    ignores: [
      '**/node_modules/**',
      '**/dist/**',
      '**/dist-test/**',
      '**/.granite/**',
      '**/.next/**',
      '**/next-env.d.ts',
      '**/router.gen.ts',
      'app/**',
      // 다른 세션의 worktree·빌드 결과 (gitignore 지만 ESLint 는 gitignore 를 읽지 않는다)
      '.claude/**',
      'supabase/**',
      'tool/**',
      '.deploy/**',
      '.fvm/**',
    ],
  },
  js.configs.recommended,
  ...tseslint.configs.recommended,
  {
    languageOptions: {
      globals: { ...globals.node },
    },
  },
  {
    files: ['packages/**/*.{ts,tsx}'],
    rules: {
      'no-restricted-imports': [
        'error',
        {
          patterns: [
            {
              group: platformSdks,
              message: '공통 패키지에서는 플랫폼 SDK 를 쓰지 않는다. @dukbune/platform 인터페이스를 쓰고, 구현은 apps/*/src/adapters 에 둔다.',
            },
          ],
        },
      ],
    },
  },
  {
    // 운영 CMS (Next.js): 브라우저와 서버 코드가 함께 있다
    files: ['apps/admin/**/*.{ts,tsx}'],
    languageOptions: {
      globals: { ...globals.browser, ...globals.node },
    },
  },
  {
    files: ['**/*.config.js', '**/babel.config.js', '**/jest.config.js', '**/react-native.config.js'],
    languageOptions: { sourceType: 'commonjs' },
    rules: { '@typescript-eslint/no-require-imports': 'off' },
  },
);
