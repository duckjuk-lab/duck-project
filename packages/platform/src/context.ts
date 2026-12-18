import { createContext, createElement, useContext, type ReactNode } from 'react';
import type { Platform } from './types';

const PlatformContext = createContext<Platform | null>(null);

export function PlatformProvider({ platform, children }: { platform: Platform; children: ReactNode }) {
  return createElement(PlatformContext.Provider, { value: platform }, children);
}

/** 화면에서 플랫폼 기능을 꺼내 쓴다. 앱이 PlatformProvider 로 구현을 끼워야 한다 */
export function usePlatform(): Platform {
  const platform = useContext(PlatformContext);
  if (!platform) throw new Error('PlatformProvider 안에서만 usePlatform 을 쓸 수 있어요');
  return platform;
}
