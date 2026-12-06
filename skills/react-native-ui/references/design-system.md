# Design System: Tokens, Theme, Primitives

## Contents
1. Principles
2. Tokens
3. Theme provider
4. Primitives
5. Variants
6. Layout and safe areas
7. Accessibility
8. Platform conventions
9. Nativewind alternative
10. Anti-patterns

## 1. Principles

- **Single source of truth:** all visual decisions live in `shared/theme`. Feature code references tokens only.
- **Semantic over literal:** name by role (`textSecondary`, `surface`), not by value (`gray500`).
- **Few options:** a short, fixed scale for spacing, type, radius and elevation. Fewer choices produce a more consistent UI.
- **Composable primitives:** screens are built from `Box`, `Text`, `Button`, `Card`, `Input`, `Screen`, never from raw `View` + styles repeated everywhere.

## 2. Tokens

```ts
// shared/theme/tokens.ts

// Raw palette: the ONLY place hex values appear.
const palette = {
  indigo500: '#4F46E5', indigo600: '#4338CA', indigo400: '#818CF8',
  gray0: '#FFFFFF', gray50: '#F9FAFB', gray100: '#F3F4F6', gray200: '#E5E7EB',
  gray500: '#6B7280', gray700: '#374151', gray900: '#111827', gray950: '#0B0F19',
  red500: '#EF4444', green500: '#22C55E', amber500: '#F59E0B',
} as const;

export const lightColors = {
  background: palette.gray50,
  surface: palette.gray0,
  surfaceMuted: palette.gray100,
  border: palette.gray200,
  textPrimary: palette.gray900,
  textSecondary: palette.gray500,
  textOnPrimary: palette.gray0,
  primary: palette.indigo500,
  primaryPressed: palette.indigo600,
  danger: palette.red500,
  success: palette.green500,
  warning: palette.amber500,
} as const;

export type ColorToken = keyof typeof lightColors;
export const darkColors: Record<ColorToken, string> = {
  background: palette.gray950,
  surface: palette.gray900,
  surfaceMuted: palette.gray700,
  border: palette.gray700,
  textPrimary: palette.gray50,
  textSecondary: palette.gray200,
  textOnPrimary: palette.gray0,
  primary: palette.indigo400,
  primaryPressed: palette.indigo500,
  danger: palette.red500,
  success: palette.green500,
  warning: palette.amber500,
};

// 4-pt spacing scale
export const spacing = { xs: 4, sm: 8, md: 12, lg: 16, xl: 24, xxl: 32 } as const;
export type SpacingToken = keyof typeof spacing;

export const radius = { sm: 6, md: 10, lg: 16, pill: 999 } as const;

export const typography = {
  display: { fontSize: 32, lineHeight: 40, fontWeight: '700' },
  title:   { fontSize: 22, lineHeight: 28, fontWeight: '600' },
  heading: { fontSize: 18, lineHeight: 24, fontWeight: '600' },
  body:    { fontSize: 16, lineHeight: 22, fontWeight: '400' },
  caption: { fontSize: 13, lineHeight: 18, fontWeight: '400' },
  label:   { fontSize: 14, lineHeight: 18, fontWeight: '500' },
} as const;
export type TextVariant = keyof typeof typography;

export const elevation = {
  none: {},
  card: { shadowColor: '#000', shadowOpacity: 0.08, shadowRadius: 8, shadowOffset: { width: 0, height: 2 }, elevation: 2 },
  modal: { shadowColor: '#000', shadowOpacity: 0.16, shadowRadius: 16, shadowOffset: { width: 0, height: 6 }, elevation: 8 },
} as const;

export const hitSlop = { top: 8, bottom: 8, left: 8, right: 8 } as const;
export const minTouchTarget = 44;
```

Tips:
- Pick one font family (system font, or one custom family loaded with `expo-font`) and define weights in `typography`. Load fonts before rendering the app.
- Use opacity tokens or `colorWithAlpha(color, 0.12)` for tints rather than new hex values.
- Keep the primary hue constant across themes; adjust lightness for contrast.

## 3. Theme provider

```tsx
// shared/theme/ThemeProvider.tsx
import { createContext, useContext, useMemo, type ReactNode } from 'react';
import { useColorScheme } from 'react-native';
import { lightColors, darkColors, spacing, radius, typography, elevation } from './tokens';

const buildTheme = (scheme: 'light' | 'dark') => ({
  scheme,
  colors: scheme === 'dark' ? darkColors : lightColors,
  spacing, radius, typography, elevation,
});
export type Theme = ReturnType<typeof buildTheme>;

const ThemeContext = createContext<Theme>(buildTheme('light'));

export function ThemeProvider({ children, forced }: { children: ReactNode; forced?: 'light' | 'dark' }) {
  const system = useColorScheme() === 'dark' ? 'dark' : 'light';
  const scheme = forced ?? system;
  const theme = useMemo(() => buildTheme(scheme), [scheme]);
  return <ThemeContext.Provider value={theme}>{children}</ThemeContext.Provider>;
}

export const useTheme = () => useContext(ThemeContext);
```

Styles that depend on the theme use a small helper so `StyleSheet.create` is still called once per theme change, not per render:

```tsx
// shared/theme/makeStyles.ts
import { useMemo } from 'react';
import { StyleSheet } from 'react-native';
import { useTheme, type Theme } from './ThemeProvider';

export function makeStyles<T extends StyleSheet.NamedStyles<T>>(factory: (theme: Theme) => T) {
  return () => {
    const theme = useTheme();
    return useMemo(() => StyleSheet.create(factory(theme)), [theme]);
  };
}
```

Usage:

```tsx
const useStyles = makeStyles(({ colors, spacing, radius }) => ({
  card: { backgroundColor: colors.surface, padding: spacing.lg, borderRadius: radius.md },
}));

export function InfoCard({ children }: { children: ReactNode }) {
  const styles = useStyles();
  return <View style={styles.card}>{children}</View>;
}
```

## 4. Primitives

Keep primitives small, typed and token-driven.

```tsx
// shared/ui/Text.tsx
import { Text as RNText, type TextProps as RNTextProps } from 'react-native';
import { useTheme } from '@/shared/theme';
import type { ColorToken, TextVariant } from '@/shared/theme/tokens';

interface TextProps extends RNTextProps {
  variant?: TextVariant;
  color?: ColorToken;
}

export function Text({ variant = 'body', color = 'textPrimary', style, ...rest }: TextProps) {
  const { typography, colors } = useTheme();
  return <RNText {...rest} style={[typography[variant], { color: colors[color] }, style]} />;
}
```

```tsx
// shared/ui/Box.tsx
import { View, type ViewProps } from 'react-native';
import { useTheme } from '@/shared/theme';
import type { ColorToken, SpacingToken } from '@/shared/theme/tokens';

interface BoxProps extends ViewProps {
  padding?: SpacingToken;
  gap?: SpacingToken;
  row?: boolean;
  align?: 'flex-start' | 'center' | 'flex-end' | 'stretch';
  justify?: 'flex-start' | 'center' | 'flex-end' | 'space-between';
  bg?: ColorToken;
}

export function Box({ padding, gap, row, align, justify, bg, style, ...rest }: BoxProps) {
  const { spacing, colors } = useTheme();
  return (
    <View
      {...rest}
      style={[
        {
          padding: padding && spacing[padding],
          gap: gap && spacing[gap],
          flexDirection: row ? 'row' : 'column',
          alignItems: align,
          justifyContent: justify,
          backgroundColor: bg && colors[bg],
        },
        style,
      ]}
    />
  );
}
```

```tsx
// shared/ui/Button.tsx
import { ActivityIndicator, Pressable, StyleSheet } from 'react-native';
import { useTheme } from '@/shared/theme';
import { minTouchTarget } from '@/shared/theme/tokens';
import { Text } from './Text';

type ButtonVariant = 'primary' | 'secondary' | 'ghost' | 'danger';

interface ButtonProps {
  title: string;
  onPress: () => void;
  variant?: ButtonVariant;
  disabled?: boolean;
  loading?: boolean;
}

export function Button({ title, onPress, variant = 'primary', disabled, loading }: ButtonProps) {
  const { colors, spacing, radius } = useTheme();
  const bg = { primary: colors.primary, secondary: colors.surfaceMuted, ghost: 'transparent', danger: colors.danger }[variant];
  const fg = variant === 'secondary' || variant === 'ghost' ? 'textPrimary' : 'textOnPrimary';
  const isDisabled = disabled || loading;

  return (
    <Pressable
      accessibilityRole="button"
      accessibilityState={{ disabled: isDisabled, busy: loading }}
      disabled={isDisabled}
      onPress={onPress}
      style={({ pressed }) => [
        styles.base,
        { backgroundColor: bg, borderRadius: radius.md, paddingHorizontal: spacing.lg, opacity: isDisabled ? 0.5 : pressed ? 0.85 : 1 },
      ]}
    >
      {loading ? <ActivityIndicator color={colors.textOnPrimary} /> : <Text variant="label" color={fg}>{title}</Text>}
    </Pressable>
  );
}

const styles = StyleSheet.create({
  base: { minHeight: minTouchTarget, alignItems: 'center', justifyContent: 'center' },
});
```

Recommended primitive set: `Screen` (safe area + background + optional scroll), `Box`, `Text`, `Button`, `IconButton`, `Input`, `Card`, `Avatar`, `Divider`, `Badge`, `ListItem`, `LoadingState`, `EmptyState`, `ErrorState`, `Sheet/Modal` wrapper. Export from `shared/ui/index.ts`.

## 5. Variants

- Use a closed union for each axis (`variant`, `size`, `tone`). Do not accept arbitrary `style` overrides for color or spacing on primitives. If a design needs something new, add a variant.
- Allow `style` only for layout concerns (`flex`, `alignSelf`, margins) on wrapper-level components.
- Map variants through lookup objects, not nested ternaries.

## 6. Layout and safe areas

- Wrap each screen in `Screen`, which applies `SafeAreaView` (from `react-native-safe-area-context`) and the `background` token.
- Prefer `flex`, `gap` and `padding` tokens over fixed widths and heights. Test on a small phone, a large phone and a tablet/landscape.
- Use `KeyboardAvoidingView` (iOS `padding`) or a keyboard-controller library on form screens. Dismiss keyboard on scroll (`keyboardDismissMode`).
- Horizontal page padding is a single token (`spacing.lg`) applied by `Screen`, not repeated in each screen.
- Use `StyleSheet.hairlineWidth` for dividers.

## 7. Accessibility

- Every interactive element: `accessibilityRole`, `accessibilityLabel` (when text is not self-explanatory), `accessibilityState`.
- Touch targets at least 44×44 pt; extend small icons with `hitSlop`.
- Text contrast at least 4.5:1 (3:1 for large text); never convey state by color alone (add icon or text).
- Support dynamic type: allow font scaling, avoid fixed-height text containers, cap with `maxFontSizeMultiplier` where layout would break.
- Respect reduced motion (`useReducedMotion` from Reanimated) for non-essential animation.
- Order elements logically for screen readers; hide decorative images with `accessible={false}`.

## 8. Platform conventions

- Use native navigation chrome (large titles, back swipe, tab bars) rather than custom headers.
- Use `Platform.select` only in primitives or theme, not scattered in features.
- Haptics: light impact for toggles/selection, success/error notification for outcomes. Do not overuse.
- Use SF Symbols / Material icons consistently via one icon component (`Icon name="..."`); do not mix icon libraries.
- Images: use `expo-image` with a placeholder, fixed aspect ratios and `contentFit`.

## 9. Nativewind alternative

If the project uses Nativewind (Tailwind classes):
- Map the same semantic tokens into `tailwind.config.js` (`colors.background`, `colors.primary`, spacing scale) and forbid arbitrary values like `bg-[#123456]` or `p-[13px]`.
- Define dark variants via CSS variables so components use `bg-background text-foreground` and never `dark:` overrides in feature code.
- Still wrap repeated class strings in primitives (`Button`, `Card`) using `cva`/variants.
- Do not mix Nativewind and `StyleSheet` in the same component.

## 10. Anti-patterns

- `color: '#333'`, `padding: 13`, `fontSize: 15` in a feature file
- `isDark ? '#fff' : '#000'` inside components
- Copy-pasted `StyleSheet` blocks across screens
- Passing `style={{ ... }}` with new inline objects to every row of a list
- Three different "primary" blues, or two different card radii
- Custom JS header/tab bar that mimics native
- Deeply nested ternaries for variant styles
- Multiple icon sets and multiple fonts without a decision
