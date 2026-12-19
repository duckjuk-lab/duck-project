import type { ReactTestRendererJSON } from 'react-test-renderer';

type Node = ReactTestRendererJSON | string;
const hidden = (p: Record<string, unknown>) =>
  p.accessibilityElementsHidden === true || p.importantForAccessibility === 'no-hide-descendants' || p['aria-hidden'] === true || (p.style as { display?: string } | undefined)?.display === 'none';

function textOf(n: Node): string {
  if (typeof n === 'string') return n;
  if (hidden(n.props)) return '';
  if (typeof n.props.accessibilityLabel === 'string') return n.props.accessibilityLabel;
  return (n.children ?? []).map(textOf).filter(Boolean).join(n.type === 'Text' ? '' : ' ');
}

/**
 * 화면 낭독기가 차례로 읽는 것. VoiceOver·TalkBack 의 기본 규칙만 흉내 낸다:
 * accessible 인 묶음은 한 번에(라벨이 있으면 라벨만), 나머지 글자는 하나씩, 숨긴 것은 건너뛴다.
 * 시트(Modal)가 열려 있으면 시트 안만 읽는다.
 */
export function spoken(tree: ReactTestRendererJSON | ReactTestRendererJSON[] | null): string[] {
  const out: string[] = [];
  const roots = (Array.isArray(tree) ? tree : tree ? [tree] : []) as Node[];
  const findModal = (n: Node): Node | null => {
    if (typeof n === 'string') return null;
    if (n.type === 'Modal' && n.props.visible !== false) return n;
    for (const c of n.children ?? []) {
      const m = findModal(c as Node);
      if (m) return m;
    }
    return null;
  };
  const walk = (n: Node) => {
    if (typeof n === 'string' || hidden(n.props)) return;
    const p = n.props;
    const stop = p.accessible === true || (n.type === 'Text' && p.accessible !== false) || n.type === 'TextInput' || n.type.includes('Switch');
    if (stop) {
      const s = (p.accessibilityState ?? {}) as Record<string, unknown>;
      const states = ['checked', 'selected', 'expanded', 'disabled', 'busy'].filter((k) => s[k] !== undefined && (s[k] || k === 'checked' || k === 'expanded')).map((k) => (s[k] ? k : `not ${k}`));
      const tags = [p.accessibilityRole, ...states, p.accessibilityLiveRegion && 'live'].filter(Boolean).join(' ');
      out.push(`${textOf(n) || '(이름 없음)'}${tags ? ` [${tags}]` : ''}`);
      return;
    }
    (n.children ?? []).forEach((c) => walk(c as Node));
  };
  const modal = roots.map(findModal).find(Boolean);
  (modal ? [modal] : roots).forEach(walk);
  return out;
}
