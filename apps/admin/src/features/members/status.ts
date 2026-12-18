export const STATUS_LABEL: Record<string, { label: string; tone: 'green' | 'red' | 'gray' }> = {
  active: { label: '정상', tone: 'green' },
  suspended: { label: '이용 제한', tone: 'red' },
  withdrawn: { label: '탈퇴', tone: 'gray' },
};
