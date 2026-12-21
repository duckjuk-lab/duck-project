/** 가로로 넘기는 목록에서 한 칸(칸 너비 + 간격)씩 멈추게 한다. Flutter SnapScrollPhysics. `<ScrollView horizontal {...snapTo(칸)}>` */
export function snapTo(itemExtent: number) {
  return { snapToInterval: itemExtent, snapToAlignment: 'start', decelerationRate: 'fast' } as const;
}
