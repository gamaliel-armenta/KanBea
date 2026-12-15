# Páginas y árboles de dependencias

Cada árbol sigue imports locales (`#lib`, `$lib` y relativos) desde la página y su `+page.server.ts` cuando existe. Los paquetes de `node_modules` y los módulos de SvelteKit (`$app`, `$env`) se omiten. La lista sirve como candidata para `--context-file`; aplicar presupuesto de payload al diseñar.

## /board

Entry: `src/routes/(app)/board/+page.svelte`
Dependencies:
- `src/routes/(app)/board/+page.svelte`
-   `src/lib/api/client.ts`
-     `src/lib/supabase/client.ts`
-   `src/lib/auth/roles.ts`
-     `src/lib/types.ts`
-   `src/lib/components/BoardColumn.svelte`
-     `src/lib/components/TaskCard.svelte`
-       `src/lib/components/KindIcon.svelte`
-         `src/lib/types.ts`
-       `src/lib/types.ts`
-     `src/lib/types.ts`
-   `src/lib/components/FriendlyNotice.svelte`
-     `src/lib/components/Mascot.svelte`
-   `src/lib/components/SkeletonBoard.svelte`
-     `src/lib/components/SkeletonCard.svelte`
-   `src/lib/components/TaskCreateDialog.svelte`
-     `src/lib/api/client.ts`
-       `src/lib/supabase/client.ts`
-     `src/lib/types.ts`
-   `src/lib/components/TaskDetailDialog.svelte`
-     `src/lib/api/client.ts`
-       `src/lib/supabase/client.ts`
-     `src/lib/supabase/client.ts`
-     `src/lib/types.ts`
-   `src/lib/stores/session.svelte.ts`
-     `src/lib/api/client.ts`
-       `src/lib/supabase/client.ts`
-     `src/lib/supabase/client.ts`
-     `src/lib/types.ts`
-   `src/lib/supabase/client.ts`
-   `src/lib/types.ts`

Server entry: `src/routes/(app)/board/+page.server.ts`
Server dependencies:
- `src/routes/(app)/board/+page.server.ts`
-   `src/lib/types.ts`

## /reviews

Entry: `src/routes/(app)/reviews/+page.svelte`
Dependencies:
- `src/routes/(app)/reviews/+page.svelte`
-   `src/lib/auth/roles.ts`
-     `src/lib/types.ts`
-   `src/lib/components/FriendlyNotice.svelte`
-     `src/lib/components/Mascot.svelte`
-   `src/lib/components/SkeletonList.svelte`
-   `src/lib/reviews/templates.ts`
-     `src/lib/types.ts`
-   `src/lib/stores/session.svelte.ts`
-     `src/lib/api/client.ts`
-       `src/lib/supabase/client.ts`
-     `src/lib/supabase/client.ts`
-     `src/lib/types.ts`
-   `src/lib/types.ts`

Server entry: `src/routes/(app)/reviews/+page.server.ts`
Server dependencies:
- `src/routes/(app)/reviews/+page.server.ts`
-   `src/lib/types.ts`

## /reviews/[id]

Entry: `src/routes/(app)/reviews/[id]/+page.svelte`
Dependencies:
- `src/routes/(app)/reviews/[id]/+page.svelte`
-   `src/lib/auth/roles.ts`
-     `src/lib/types.ts`
-   `src/lib/reviews/templates.ts`
-     `src/lib/types.ts`
-   `src/lib/stores/session.svelte.ts`
-     `src/lib/api/client.ts`
-       `src/lib/supabase/client.ts`
-     `src/lib/supabase/client.ts`
-     `src/lib/types.ts`
-   `src/lib/supabase/client.ts`
-   `src/lib/types.ts`

Server entry: `src/routes/(app)/reviews/[id]/+page.server.ts`
Server dependencies:
- `src/routes/(app)/reviews/[id]/+page.server.ts`
-   `src/lib/types.ts`

## /docs

Entry: `src/routes/(app)/docs/+page.svelte`
Dependencies:
- `src/routes/(app)/docs/+page.svelte`
-   `src/lib/auth/roles.ts`
-     `src/lib/types.ts`
-   `src/lib/components/FriendlyNotice.svelte`
-     `src/lib/components/Mascot.svelte`
-   `src/lib/components/SkeletonList.svelte`
-   `src/lib/docs/meta.ts`
-     `src/lib/types.ts`
-   `src/lib/stores/session.svelte.ts`
-     `src/lib/api/client.ts`
-       `src/lib/supabase/client.ts`
-     `src/lib/supabase/client.ts`
-     `src/lib/types.ts`
-   `src/lib/types.ts`

Server entry: `src/routes/(app)/docs/+page.server.ts`
Server dependencies:
- `src/routes/(app)/docs/+page.server.ts`
-   `src/lib/types.ts`

## /docs/[id]

Entry: `src/routes/(app)/docs/[id]/+page.svelte`
Dependencies:
- `src/routes/(app)/docs/[id]/+page.svelte`
-   `src/lib/auth/roles.ts`
-     `src/lib/types.ts`
-   `src/lib/components/MarkdownPreview.svelte`
-   `src/lib/docs/meta.ts`
-     `src/lib/types.ts`
-   `src/lib/stores/session.svelte.ts`
-     `src/lib/api/client.ts`
-       `src/lib/supabase/client.ts`
-     `src/lib/supabase/client.ts`
-     `src/lib/types.ts`
-   `src/lib/supabase/client.ts`
-   `src/lib/types.ts`

Server entry: `src/routes/(app)/docs/[id]/+page.server.ts`
Server dependencies:
- `src/routes/(app)/docs/[id]/+page.server.ts`
-   `src/lib/types.ts`

## /project/[module]

Entry: `src/routes/(app)/project/[module]/+page.svelte`
Dependencies:
- `src/routes/(app)/project/[module]/+page.svelte`
-   `src/lib/auth/roles.ts`
-     `src/lib/types.ts`
-   `src/lib/components/FriendlyNotice.svelte`
-     `src/lib/components/Mascot.svelte`
-   `src/lib/components/Mascot.svelte`
-   `src/lib/components/ProjectTabs.svelte`
-     `src/lib/project/modules.ts`
-   `src/lib/project/modules.ts`
-   `src/lib/stores/session.svelte.ts`
-     `src/lib/api/client.ts`
-       `src/lib/supabase/client.ts`
-     `src/lib/supabase/client.ts`
-     `src/lib/types.ts`

Server entry: `src/routes/(app)/project/[module]/+page.server.ts`
Server dependencies:
- `src/routes/(app)/project/[module]/+page.server.ts`
-   `src/lib/project/modules.ts`

## /project/guide

Entry: `src/routes/(app)/project/guide/+page.svelte`
Dependencies:
- `src/routes/(app)/project/guide/+page.svelte`
-   `src/lib/components/Mascot.svelte`
-   `src/lib/components/ProjectTabs.svelte`
-     `src/lib/project/modules.ts`

## /metrics

Entry: `src/routes/(app)/metrics/+page.svelte`
Dependencies:
- `src/routes/(app)/metrics/+page.svelte`
-   `src/lib/api/client.ts`
-     `src/lib/supabase/client.ts`
-   `src/lib/stores/session.svelte.ts`
-     `src/lib/api/client.ts`
-       `src/lib/supabase/client.ts`
-     `src/lib/supabase/client.ts`
-     `src/lib/types.ts`
-   `src/lib/types.ts`

## /agreements

Entry: `src/routes/(app)/agreements/+page.svelte`
Dependencies:
- `src/routes/(app)/agreements/+page.svelte`
-   `src/lib/auth/roles.ts`
-     `src/lib/types.ts`
-   `src/lib/components/FriendlyNotice.svelte`
-     `src/lib/components/Mascot.svelte`
-   `src/lib/stores/session.svelte.ts`
-     `src/lib/api/client.ts`
-       `src/lib/supabase/client.ts`
-     `src/lib/supabase/client.ts`
-     `src/lib/types.ts`
-   `src/lib/types.ts`

Server entry: `src/routes/(app)/agreements/+page.server.ts`
Server dependencies:
- `src/routes/(app)/agreements/+page.server.ts`
-   `src/lib/types.ts`

## /feedback

Entry: `src/routes/(app)/feedback/+page.svelte`
Dependencies:
- `src/routes/(app)/feedback/+page.svelte`
-   `src/lib/auth/roles.ts`
-     `src/lib/types.ts`
-   `src/lib/components/FriendlyNotice.svelte`
-     `src/lib/components/Mascot.svelte`

Server entry: `src/routes/(app)/feedback/+page.server.ts`
Server dependencies:
- `src/routes/(app)/feedback/+page.server.ts`
-   `src/lib/types.ts`

## /login

Entry: `src/routes/login/+page.svelte`
Dependencies:
- `src/routes/login/+page.svelte`
-   `src/lib/components/Mascot.svelte`

Server entry: `src/routes/login/+page.server.ts`
Server dependencies:
- `src/routes/login/+page.server.ts`

