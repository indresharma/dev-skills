# Architecture and Separation of Concerns

## Contents
1. Dependency rule
2. Feature module anatomy
3. Worked example
4. Navigation and providers
5. State placement
6. Naming and imports
7. Testing
8. Refactoring a messy screen

## 1. Dependency rule

```
app  ──►  features  ──►  shared
            │              ▲
            └──────────────┘   (features may use shared; never the reverse)
```

- `shared/` knows nothing about any feature.
- A feature never imports another feature's internals. If two features need the same thing, either (a) move it to `shared/`, or (b) import from the other feature's `index.ts` public API only.
- `app/` is the only place that wires features together (navigation, providers).

Enforce with ESLint (`import/no-restricted-paths` or `eslint-plugin-boundaries`) so the rule survives team growth:

```js
// eslint.config.js (excerpt)
'import/no-restricted-paths': ['error', { zones: [
  { target: './src/shared', from: './src/features' },
  { target: './src/features/auth', from: './src/features', except: ['./auth'] },
]}]
```

## 2. Feature module anatomy

```
features/profile/
├── components/
│   ├── ProfileHeader.tsx
│   └── ProfileStatsRow.tsx
├── hooks/
│   ├── useProfile.ts          # fetch + cache + map
│   └── useEditProfileForm.ts  # form state + validation
├── services/
│   └── profileService.ts      # API calls, DTO -> domain mapping
├── screens/
│   ├── ProfileScreen.tsx
│   └── EditProfileScreen.tsx
├── types.ts                   # domain types (Profile), not DTOs
└── index.ts                   # public API
```

`index.ts` exports only what the outside needs, typically the screens and a few types:

```ts
export { ProfileScreen } from './screens/ProfileScreen';
export type { Profile } from './types';
```

## 3. Worked example

**Service**: async I/O only, no React.

```ts
// features/profile/services/profileService.ts
import { http } from '@/shared/services/http';
import type { Profile } from '../types';

interface ProfileDto { id: string; full_name: string; avatar_url: string | null }

const toProfile = (dto: ProfileDto): Profile => ({
  id: dto.id,
  name: dto.full_name,
  avatarUrl: dto.avatar_url ?? undefined,
});

export async function fetchProfile(id: string): Promise<Profile> {
  const dto = await http.get<ProfileDto>(`/profiles/${id}`);
  return toProfile(dto);
}
```

**Hook**: state and orchestration, returns plain data and callbacks.

```ts
// features/profile/hooks/useProfile.ts
import { useQuery } from '@tanstack/react-query';
import { fetchProfile } from '../services/profileService';

export function useProfile(id: string) {
  const { data, isLoading, error, refetch } = useQuery({
    queryKey: ['profile', id],
    queryFn: () => fetchProfile(id),
  });
  return { profile: data, isLoading, error, refresh: refetch };
}
```

**Component**: pure presentation, typed props, tokens only.

```tsx
// features/profile/components/ProfileHeader.tsx
import { Box, Text } from '@/shared/ui';
import { Avatar } from '@/shared/ui/Avatar';
import type { Profile } from '../types';

interface ProfileHeaderProps { profile: Profile }

export function ProfileHeader({ profile }: ProfileHeaderProps) {
  return (
    <Box align="center" gap="md" padding="lg">
      <Avatar uri={profile.avatarUrl} size="lg" />
      <Text variant="title">{profile.name}</Text>
    </Box>
  );
}
```

**Screen**: composition and states only.

```tsx
// features/profile/screens/ProfileScreen.tsx
import { Screen, LoadingState, ErrorState } from '@/shared/ui';
import { useProfile } from '../hooks/useProfile';
import { ProfileHeader } from '../components/ProfileHeader';

export function ProfileScreen({ id }: { id: string }) {
  const { profile, isLoading, error, refresh } = useProfile(id);

  if (isLoading) return <LoadingState />;
  if (error || !profile) return <ErrorState onRetry={refresh} />;

  return (
    <Screen>
      <ProfileHeader profile={profile} />
    </Screen>
  );
}
```

Every data-driven screen handles **loading, error, empty and success**. Put these shared states in `shared/ui`.

## 4. Navigation and providers

- Navigation config lives in `app/`. Screens receive typed params; they do not know their parent navigator.
- Provide cross-cutting concerns once, in `app/providers/AppProviders.tsx`: theme, query client, safe-area, gesture handler root, i18n, auth session.
- With Expo Router, route files in `/app` should be 5-15 lines: import the screen from its feature and render it.

```tsx
// app/(tabs)/profile.tsx
import { ProfileScreen } from '@/features/profile';
export default function Route() { return <ProfileScreen id="me" />; }
```

## 5. State placement

| State kind | Where |
|---|---|
| Server data (lists, entities) | Query library (TanStack Query / SWR) inside feature hooks |
| Local UI state (open/closed, input text) | `useState` in the component or its hook |
| Cross-screen client state (session, cart) | Small store (Zustand / Context) in the owning feature, exposed via a hook |
| Persisted settings (theme, locale) | `shared/services/storage` + a hook |
| Derived values | Compute in render or `useMemo`; never store |

Do not put everything in one global store. Do not mirror server data into a client store.

## 6. Naming and imports

- Folders `kebab-case` or `camelCase` (pick one per project); component files `PascalCase.tsx`; hook files `useXxx.ts`; services `xxxService.ts`.
- Path alias `@/*` → `src/*` in `tsconfig.json` and Babel/Metro config.
- Import order: React/RN → third-party → `@/shared` → `@/features` → relative.
- Avoid wildcard "barrel everything" `index.ts` files inside `components/`; they hurt tree-shaking and create cycles. A barrel per feature (public API) and per `shared/ui` is enough.

## 7. Testing

- **Services / utils:** unit tests, no mocking React.
- **Hooks:** `@testing-library/react-native` `renderHook`.
- **Components:** render with `ThemeProvider` via a `renderWithProviders` helper in `shared/testing/`.
- **Screens:** a few integration tests for the happy path and error state.
- Co-locate tests: `ProfileHeader.test.tsx` next to `ProfileHeader.tsx`.

## 8. Refactoring a messy screen

When given a 400-line screen with fetch calls, inline styles and nested ternaries:

1. Extract types and DTO mapping → `types.ts`, `services/`.
2. Extract data + state → `hooks/useXxx.ts`.
3. Extract repeated JSX blocks → `components/`, each with a typed props interface.
4. Replace raw colors/spacing/fonts with tokens and shared primitives.
5. Add loading/error/empty states.
6. Leave the screen as a short composition. Keep behavior identical; do not change functionality while restructuring.
