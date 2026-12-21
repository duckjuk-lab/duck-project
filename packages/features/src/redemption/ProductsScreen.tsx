import { useState } from 'react';
import { View, useWindowDimensions } from 'react-native';
import { formatNumber, formatPoint } from '@dukbune/core';
import { ChipTabs, EmojiTile, FlowScaffold, Tap, Text, radius, space } from '@dukbune/ui';
import { useNavigator } from '../app/navigation';
import { useWallet } from '../app/server';
import { sampleProducts, type Product } from '../sample/catalog';
import { useOpenProduct } from '../sample/useOpenProduct';

type Category = 'all' | '카페' | '편의점' | '상품권';
const categories: readonly { id: Category; label: string }[] = [
  { id: 'all', label: '전체' },
  { id: '카페', label: '카페' },
  { id: '편의점', label: '편의점' },
  { id: '상품권', label: '상품권' },
];
const gap = space.s12;

/** 포인트로 바꿀 수 있는 상품 전체 (공급사 계약 전이라 예시 상품). Flutter: redemption/presentation/products_screen.dart */
export function ProductsScreen() {
  const nav = useNavigator();
  const open = useOpenProduct();
  const points = useWallet().data?.points ?? 0;
  const [category, setCategory] = useState<Category>('all');
  const { width: windowWidth } = useWindowDimensions();
  const [inner, setInner] = useState(windowWidth - space.s20 * 2);
  const width = Math.floor((inner - gap) / 2);
  const products = sampleProducts.filter((p) => category === 'all' || p.category.includes(category));
  return (
    <FlowScaffold title="포인트로 교환" onLeading={nav.back}>
      <View style={{ paddingTop: space.s4, paddingBottom: space.s40 }}>
        <Text color="sub" accessibilityLabel={`지금 ${formatNumber(points)}포인트로 바꿀 수 있어요`} style={{ paddingHorizontal: space.s20, marginBottom: space.s16 }}>
          지금 <Text weight="heavy" color="primaryStrong">{formatPoint(points)}</Text>로 바꿀 수 있어요
        </Text>
        <ChipTabs items={categories} value={category} onChange={setCategory} />
        <View style={{ marginTop: space.s20, paddingHorizontal: space.s20 }}>
          <View onLayout={(e) => setInner(e.nativeEvent.layout.width)} style={{ flexDirection: 'row', flexWrap: 'wrap', columnGap: gap, rowGap: space.s24 }}>
            {products.map((p) => (
              <ProductCard key={p.id} product={p} width={width} shortBy={p.price - points} onPress={() => open(p.id)} />
            ))}
          </View>
        </View>
      </View>
    </FlowScaffold>
  );
}

/** shortBy: 0 보다 크면 그만큼 모자람 */
function ProductCard({ product, width, shortBy, onPress }: { product: Product; width: number; shortBy: number; onPress: () => void }) {
  const short = shortBy > 0 ? `${formatPoint(shortBy)} 더 모으면 돼요` : null;
  return (
    <Tap plain onPress={onPress} accessibilityLabel={[product.category, product.name, `${formatNumber(product.price)}포인트`, short].filter(Boolean).join(', ')} testID={`product-${product.id}`} style={{ width }}>
      <EmojiTile name={product.emoji} color={product.tile} tileSize={width} emojiSize={width * 0.56} tileRadius={radius.cardSm} />
      <Text size="caption" color="sub" style={{ marginTop: space.s10 }}>
        {product.category}
      </Text>
      <Text weight="medium" numberOfLines={2} style={{ marginTop: space.s2 }}>
        {product.name}
      </Text>
      <Text size="title5" weight="heavy" style={{ marginTop: space.s2 }}>{formatPoint(product.price)}</Text>
      {short ? (
        <Text size="caption" weight="semibold" color="sub">
          {short}
        </Text>
      ) : null}
    </Tap>
  );
}
