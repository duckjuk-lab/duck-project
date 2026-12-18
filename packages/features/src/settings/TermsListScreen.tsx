import { ScrollView } from 'react-native';
import { termsItems, termsVersion } from '@dukbune/core';
import { FlowScaffold, space, Text } from '@dukbune/ui';
import { useNavigator } from '../app/navigation';
import { Expandable } from '../my/parts';

/** 약관 및 정책. 약관 전문은 확정되면 넣는다 (Flutter 도 자리만 있다) */
export function TermsListScreen() {
  const nav = useNavigator();
  return (
    <FlowScaffold title="약관 및 정책" onLeading={() => nav.back()}>
      <ScrollView>
        {termsItems.map((t) => (
          <Expandable key={t.id} title={t.label} meta={t.required ? '필수 동의' : '선택 동의'}>
            <Text color="sub" leading="normal" keepAll>
              약관 전문이 확정되면 이 자리에 들어가요.
            </Text>
          </Expandable>
        ))}
        <Text size="caption" color="sub" align="center" style={{ marginTop: space.s24 }}>
          {`약관 버전 ${termsVersion}`}
        </Text>
      </ScrollView>
    </FlowScaffold>
  );
}
