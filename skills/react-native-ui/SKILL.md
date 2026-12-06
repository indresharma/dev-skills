---
name: react-native-ui
description: Build and refactor React Native / Expo apps with maintainable, modular architecture, clear separation of concerns, a single design system (tokens, theme, primitives) and fast, native-feeling UI. Use this skill whenever the user is creating or editing React Native or Expo screens, components, navigation, lists, animations, styling or theming, scaffolding a mobile project structure, or asking for clean, consistent, production-grade mobile UI, even if they don't say "best practices" or "architecture".
---

# React Native UI

Opinionated guidance for building mobile UIs that stay readable and consistent as the app grows. Based on the structure of Vercel's `react-native-skills` (performance, animation, navigation, UI patterns, state, rendering, monorepo rules), extended with architecture and design-system rules.

## Core principles

1. **Feature-first modules.** Code is grouped by product feature, not by file type. Each feature owns its screens, components, hooks, services and types.
2. **One-way dependencies.** `app` → `features` → `shared`. Features never import from other features' internals; shared never imports from features.
3. **Separation of concerns.** UI renders. Hooks hold behavior and state. Services talk to the outside world (API, storage). Screens only compose.
4. **A single source of style truth.** No raw hex colors, magic numbers for spacing, or ad-hoc font sizes in feature code. Everything comes from theme tokens.
5. **Small, named, boring.** Components under ~150 lines, one responsibility, obvious names, explicit props, no cleverness.
6. **Native first.** Prefer native navigators, native modals, native menus and platform conventions over JS re-implementations.

## Workflow

When asked to build or change UI:

1. **Locate the feature.** Find or create `src/features/<name>/`. If the code is shared by 2+ features, it belongs in `src/shared/`.
2. **Check the design system first.** Reuse existing primitives (`Text`, `Box`, `Button`, `Card`, `Input`, `Screen`) and tokens. Add a new token or primitive only if nothing fits, then use it everywhere.
3. **Split by concern** before writing: what is data (service/hook), what is state (hook/store), what is presentation (component), what is composition (screen)?
4. **Write the UI** with tokens only, accessible roles/labels, and safe-area handling.
5. **Run the checklist** at the bottom and `scripts/check-style-leaks.sh` if a shell is available.

If the project already has conventions that differ from these (different folder names, Nativewind vs StyleSheet), **follow the project** and apply the principles within it. Consistency beats this document.

## Project structure (summary)

```
src/
├── app/                  # Entry, providers, navigation, route wiring (Expo Router: put routes in /app)
├── features/
│   └── <feature>/
│       ├── components/   # Feature-only UI
│       ├── hooks/        # Behavior + state (useXxx)
│       ├── services/     # API / storage calls, pure async functions
│       ├── screens/      # Thin composition of components + hooks
│       ├── types.ts
│       └── index.ts      # Public API of the feature (only export what others need)
├── shared/
│   ├── ui/               # Design-system primitives (Text, Button, Card...)
│   ├── theme/            # tokens, ThemeProvider, useTheme
│   ├── hooks/            # Generic hooks (useDebounce, useKeyboard)
│   ├── services/         # http client, storage, analytics
│   └── utils/            # Pure helpers (format, validate)
└── config/               # env, constants, feature flags
```

Full rules, naming, dependency enforcement and a worked example: read `references/architecture.md`.

## Layer responsibilities

| Layer | Does | Must not |
|---|---|---|
| Screen | Compose components, wire hooks, handle navigation params | Fetch data directly, hold business logic, define styles with raw values |
| Component | Render props, emit callbacks | Call APIs, read global stores directly (unless it is a container), navigate |
| Hook | State, derived data, side effects, orchestration | Return JSX, import UI components |
| Service | Async I/O, mapping DTO → domain types | Touch React, hooks or navigation |
| Util | Pure functions | Have side effects |

## Styling and design system (summary)

- Define **semantic tokens** (`colors.background`, `colors.textPrimary`, `colors.primary`, `colors.border`, `colors.danger`) rather than palette names in components. Palette values live in one file.
- Spacing on a 4-pt scale, a fixed type scale, a small radius scale, one elevation scale.
- Light and dark themes share the same token names; components never branch on color scheme.
- Build screens from primitives. Variants (`variant="primary" | "secondary" | "ghost"`, `size="sm" | "md" | "lg"`) beat one-off style props.
- Minimum touch target 44×44 pt (iOS) / 48×48 dp (Android); text contrast at least 4.5:1.
- Use `StyleSheet.create` (or Nativewind if the project already uses it) and never mix both styles of styling in one component.

Token definitions, ThemeProvider, primitive implementations and accessibility rules: read `references/design-system.md`.

## Performance and platform rules (summary)

Highest impact first:

1. **Lists:** use a virtualized list (FlashList / FlatList) for anything dynamic; memoize row components; stable `keyExtractor`; pass primitives to rows; no inline objects/functions in `renderItem`.
2. **Animation:** animate only GPU-friendly properties (`transform`, `opacity`) with Reanimated; keep work on the UI thread; use `Gesture.Tap` / gesture-handler for press-driven animation.
3. **Navigation:** native stack and native tabs over JS navigators.
4. **UI patterns:** native modals, native context menus, `contentInset` for scroll headers, `onLayout` instead of `measure()`.
5. **State:** subscribe to the smallest slice; use dispatcher-style callbacks to avoid re-creating handlers; show a fallback on first render when state is not yet available.
6. **Rendering:** all strings inside `<Text>`; never use `{value && <X/>}` with numbers or strings (use a ternary or `Boolean()`); hoist `Intl` formatters.
7. **Monorepo:** native dependencies live in the app package.

Details and code: read `references/performance-and-platform.md`.

## Code readability conventions

- **Naming:** components `PascalCase`, hooks `useCamelCase`, files match their default export (`ProfileCard.tsx`), constants `SCREAMING_SNAKE_CASE`, boolean props `isX / hasX / canX`.
- **Props:** typed with an explicit `interface XxxProps`; destructure in the signature; no spreading unknown props onto native views without intent.
- **Exports:** named exports for components and hooks; one public `index.ts` per feature; no deep imports across features (`@/features/auth`, not `@/features/auth/components/Form`).
- **Imports:** path aliases (`@/shared/ui`), grouped: react / third-party / shared / feature-local.
- **Comments:** explain *why*, not *what*. Delete dead code.
- **TypeScript:** `strict` on, no `any`, domain types separate from API DTO types.
- **Files:** one component per file; extract when a file passes ~150 lines or has more than one reason to change.

## Pre-merge checklist

- [ ] Lives in the correct feature/shared folder; no cross-feature deep imports
- [ ] Screen is thin: no fetch calls, no business logic, no raw styles
- [ ] No hard-coded colors, font sizes, spacing or radii outside `shared/theme`
- [ ] Works in light and dark themes without per-component branching
- [ ] Touch targets ≥ 44pt, accessibility `role`/`label` on interactive elements
- [ ] Safe areas respected; keyboard handled on forms
- [ ] Lists virtualized; rows memoized; no inline closures in hot paths
- [ ] Animations use transform/opacity via Reanimated
- [ ] Loading, empty, and error states exist for every data-driven view
- [ ] Types are strict; no `any`; props interface exported if reused

## Reference files

- `references/architecture.md`: structure, layering, dependency rules, worked feature example. Read when scaffolding or refactoring structure.
- `references/design-system.md`: tokens, theme, primitives, variants, accessibility. Read when styling or creating shared components.
- `references/performance-and-platform.md`: Vercel-derived rules with before/after code. Read when working on lists, animation, navigation, state or rendering.
- `scripts/check-style-leaks.sh`: greps for hard-coded colors/spacing outside the theme. Run from the project root.
