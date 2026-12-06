# Performance and Platform Rules

Derived from the rule categories in Vercel's `react-native-skills` (lists, animation, navigation, UI patterns, state, rendering, monorepo), written here in condensed form. Ordered by impact.

## Contents
1. Lists (critical)
2. Animation (high)
3. Navigation (high)
4. UI patterns (high)
5. State (medium)
6. Rendering (medium)
7. Monorepo (medium)

## 1. Lists

Use a virtualized list for any dynamic or long content. Never `.map()` inside a `ScrollView` for unbounded data.

```tsx
// Good
const renderItem = useCallback(({ item }: { item: Product }) => (
  <ProductRow id={item.id} title={item.title} price={item.price} onPress={onSelect} />
), [onSelect]);

<FlashList
  data={products}
  renderItem={renderItem}
  keyExtractor={(p) => p.id}
  estimatedItemSize={72}
/>
```

Rules:
- Memoize row components with `React.memo`; pass **primitives** (strings, numbers) or stable references, not freshly built objects.
- Stable `keyExtractor` using an id, not the index.
- No inline arrow functions or object literals inside `renderItem` that defeat memoization; hoist handlers with `useCallback` or pass the id and let the row call `onPress(id)`.
- Keep rows light: no heavy hooks, no store subscriptions per row; subscribe once in the parent.
- Use `getItemType` (FlashList) when rows differ in layout; provide `estimatedItemSize`.
- Images in rows: fixed dimensions, `expo-image` with caching and `recyclingKey`.
- Use `ListHeaderComponent` / `ListEmptyComponent` / `ListFooterComponent` instead of wrapping lists in extra scroll views.

## 2. Animation

- Use **Reanimated** for anything beyond trivial; run animations on the UI thread.
- Animate only `transform` (translate, scale, rotate) and `opacity`. Animating `width`, `height`, `top`, `left`, `margin` or `padding` triggers layout each frame.
- Prefer `useSharedValue` + `useAnimatedStyle`; use `withTiming` / `withSpring`.
- For press feedback, drive animations from gesture-handler (`Gesture.Tap()`) rather than `Pressable` state to avoid JS-thread round trips.
- With the React Compiler enabled, read/write shared values via `.get()` / `.set()` where the project's Reanimated version supports it, and destructure functions from hooks rather than relying on mutation of object properties.
- Respect reduced-motion preferences.

```tsx
const scale = useSharedValue(1);
const style = useAnimatedStyle(() => ({ transform: [{ scale: scale.value }] }));
const tap = Gesture.Tap()
  .onBegin(() => { scale.value = withTiming(0.96, { duration: 80 }); })
  .onFinalize(() => { scale.value = withTiming(1, { duration: 120 }); })
  .onEnd(() => runOnJS(onPress)());

return <GestureDetector gesture={tap}><Animated.View style={style}>{children}</Animated.View></GestureDetector>;
```

## 3. Navigation

- Use native stack and native tab navigators (`@react-navigation/native-stack`, native bottom tabs, Expo Router's native stack/tabs) instead of JS-implemented ones. They give platform transitions, gestures and accessibility for free.
- Keep screens lazy; avoid heavy work in screen module scope.
- Keep headers native; configure via screen options rather than custom header components.

## 4. UI patterns

- **Scroll headers:** use `contentInset` / `contentInsetAdjustmentBehavior="automatic"` for content under translucent headers instead of manual top padding hacks.
- **Menus:** use native context menus / action sheets (e.g. Zeego, `@react-native-menu/menu`) rather than custom popovers.
- **Modals:** prefer native modals / form sheets (`presentation: 'modal' | 'formSheet'`) over JS overlays.
- **Measuring:** read size with `onLayout`; avoid `measure()` / `measureInWindow()` except when absolutely necessary.
- **Styling:** `StyleSheet.create` or Nativewind (one of them per project).
- **Pressables:** use `Pressable` (not `TouchableOpacity`); for animated press use `Gesture.Tap`.
- **Images:** `expo-image`, not `Image`, for caching and transitions.

## 5. State

- **Minimize subscriptions:** subscribe to the smallest slice (`useStore(s => s.count)`), not the whole store. Derive in selectors.
- **Dispatcher pattern for callbacks:** expose a stable `dispatch`/actions object so callbacks passed to children do not change identity each render.
- **Fallback on first render:** if a value comes from async storage or a native module, render a sensible fallback (skeleton, default theme) rather than `null` flicker or a crash.
- Do not duplicate server state in client state; derive instead of storing.

```tsx
// Good: narrow selector, stable action
const count = useCartStore((s) => s.items.length);
const addItem = useCartStore((s) => s.addItem);
```

## 6. Rendering

- **All text in `<Text>`.** Strings outside `<Text>` crash on native. Wrap interpolated strings and conditional strings.
- **Avoid `&&` with non-booleans.** `{count && <Badge/>}` renders `0` and can crash when `count` is `0` or `''`. Use `{count > 0 ? <Badge/> : null}` or `{Boolean(count) && ...}`.
- **Hoist `Intl` objects** (`NumberFormat`, `DateTimeFormat`) to module scope or memoize; constructing them per render/row is slow.

```tsx
const priceFormatter = new Intl.NumberFormat('en-US', { style: 'currency', currency: 'USD' });
export const formatPrice = (n: number) => priceFormatter.format(n);
```

- Avoid creating components inside components; define them at module level.
- Memoize only when profiling or list rows justify it; do not wrap everything in `useMemo`/`useCallback` by default.

## 7. Monorepo

- Keep **native dependencies** (anything with iOS/Android code) in the **app** package's `package.json`, not only in shared library packages, so autolinking and a single version resolve.
- Shared packages (`ui`, `utils`) should be pure JS/TS and declare native deps as `peerDependencies`.
- Configure Metro `watchFolders` and `nodeModulesPaths` for workspaces; ensure a single copy of `react` and `react-native`.
- Mirror the same folder conventions (`features`, `shared`) inside the app package; extract to a workspace package only when a second app needs it.
