import { create } from 'zustand';
import { agreeAgeByBirthYear, toggleAllRequired, toggleTerm, type Guardian, type PetSpecies, type TermsItem } from '@dukbune/core';

/** 온보딩 중 고른 값. 마지막 단계에서 서버에 한 번에 남긴다. Flutter: onboarding.dart */
export interface OnboardingState {
  agreed: ReadonlySet<TermsItem>;
  birthYear: number | null;
  guardian: Guardian | null;
  realPetName: string;
  species: PetSpecies;
  toggle(item: TermsItem): void;
  toggleAllRequired(): void;
  setBirthYear(year: number, now: Date): void;
  selectGuardian(g: Guardian): void;
  setRealPetName(name: string): void;
  selectSpecies(s: PetSpecies): void;
  reset(): void;
}

const initial = { agreed: new Set<TermsItem>(), birthYear: null, guardian: null, realPetName: '', species: 'dog' as PetSpecies };

export const useOnboarding = create<OnboardingState>()((set) => ({
  ...initial,
  toggle: (item) => set((s) => ({ agreed: toggleTerm(s.agreed, item) })),
  toggleAllRequired: () => set((s) => ({ agreed: toggleAllRequired(s.agreed) })),
  setBirthYear: (year, now) => set((s) => ({ birthYear: year, agreed: agreeAgeByBirthYear(s.agreed, year, now) })),
  selectGuardian: (guardian) => set({ guardian }),
  setRealPetName: (realPetName) => set({ realPetName }),
  selectSpecies: (species) => set({ species }),
  reset: () => set({ ...initial, agreed: new Set() }),
}));
