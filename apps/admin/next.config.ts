import type { NextConfig } from 'next';

const config: NextConfig = {
  // 운영 도구라 검색 엔진에 노출하지 않는다 (robots 는 app/robots.ts)
  poweredByHeader: false,
};

export default config;
