import { appsInToss } from '@apps-in-toss/framework/plugins';
import { router } from '@granite-js/plugin-router';
import { defineConfig } from '@granite-js/react-native/config';

export default defineConfig({
  scheme: 'intoss',
  // 앱인토스 콘솔에 등록한 이름과 같아야 한다. 콘솔 등록 뒤 맞춘다.
  appName: 'dukbune',
  plugins: [
    appsInToss({
      brand: {
        displayName: '덕분에',
        primaryColor: '#F26B1D',
        // 콘솔에 올린 아이콘 이미지 주소로 바꾼다
        icon: '',
      },
      permissions: [],
    }),
    router(),
  ],
});
