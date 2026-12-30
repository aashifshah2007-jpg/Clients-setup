# Frontend reusable: CHHALA baseline and extraction contract

Status: **architecture and extraction specification; not yet a runnable extracted frontend**.

## Audited source

- Repository: https://github.com/aashifshah2007-jpg/Chhala-frontend-
- Branch: main
- Audited commit: ecd4d30d0df141e0b1fd04802a60ec2d50a32886
- Relevant source: index.html, admin.html, admin.js, js/, css/, data/chhala-media-manifest.json, supabase/

Do not use the older reference branch/SHAs in the previous README as the current source of truth.

## Feature inventory to preserve

### Storefront
- Homepage hero/editorial content, header, footer, category filtering, search, sorting and responsive layouts.
- Catalogue and product detail views; product images, video URLs, sizes, colours, stock state and optional 3D model URL.
- Cart with quantity changes, remove/clear, size/colour variants and persisted cart state.
- Checkout with customer details, COD or bank transfer, payment-proof image/PDF processing, order submission and confirmation.
- Customer reviews: submit pending reviews and display approved reviews.
- Lookbook/editorial pages, CMS-driven storefront settings, policies and informational pages.
- Motion/hero slider and reduced-motion-aware interactions.

### Admin
- Supabase Auth sign-in and session handling; backend bearer-token authentication.
- Admin dashboard, orders, payment-status changes, order-status changes and sales analytics.
- Product create/edit, image/video uploads, archive/restore/permanent-delete flows.
- Inventory display, stock adjustments with reason/history.
- Review moderation and storefront content/settings editing.

Do not remove or replace a feature merely because it is CHHALA-branded. Extract the behaviour first, then move brand content into configuration.

## Current client-specific coupling to remove

- `js/config.js` contains CHHALA name/copy, a production Render URL, a production Supabase URL and a public publishable key.
- Public media URL construction assumes the `product-images` bucket.
- Storefront category chips currently default to Bags, Jackets and Gloves.
- Design tokens and editorial content contain CHHALA styling/copy.
- Cart storage key is currently `baseic.cart.v1`; replace with a configurable, namespaced key (e.g. `storefront.<clientId>.cart.v1`) and migrate/ignore old keys deliberately.
- Product IDs, media manifest paths, product copy and prices must never ship as reusable sample data.

## Target module boundaries

- `src/config/client-config.js`: validated public configuration only (client ID, brand, currency, contact, feature flags, public Supabase URL/key, API URL, bucket names).
- `src/catalogue/`: public catalogue and storefront-settings adapters.
- `src/cart/`: cart state, persistence and variant validation.
- `src/checkout/`: form, validation, proof-file preparation and order-service adapter.
- `src/reviews/`: public review submission/list adapter.
- `src/components/`: header, footer, product card/detail, dialogs and shared UI.
- `src/admin/`: auth/session, API client and admin feature screens.
- `src/theme/`: tokens, layout, motion and client theme overrides.
- Keep compatibility entry points until all page imports and regression tests are migrated.

## Security requirements

- Browser configuration may contain only Supabase URL and publishable/anon key. Never include service-role or secret keys.
- Admin pages must not rely on hiding UI controls. Every protected API request must carry the current access token; the backend must verify it and check the server-side admin allowlist.
- Do not put order data or payment-proof objects in public storage.
- Uploads must have client-side UX checks and authoritative server/storage policy limits for MIME type and size. Never trust filename extensions alone.
- Escape all untrusted text before HTML interpolation; prefer textContent for dynamic plain text.
- Use `noopener,noreferrer` for new-window links.
- Respect reduced-motion preferences and keep checkout usable without animation.
- Do not persist customer details or payment proof in localStorage.

## Regression gates before calling this reusable

1. Run storefront and admin pages with an empty client configuration; no CHHALA copy, URL, products or broken media.
2. Test cart add/update/remove, invalid variants, stale product removal and client-specific storage namespace.
3. Test COD and bank-proof checkout, malformed inputs, upload rejection, timeout, duplicate submit and idempotent order response.
4. Test admin signed-out, expired session, authenticated non-admin and allowlisted admin states.
5. Test product CRUD, upload failure cleanup, archive/restore/delete, stock history, order/payment transitions and review moderation.
6. Test desktop/mobile, keyboard navigation, accessible status/error messages and reduced motion.
7. Verify all public keys are publishable keys and no secrets appear in built assets.

## Important implementation note

The reusable branch currently has no extracted application source. This document records the current feature contract and source baseline; it does not claim that the frontend has been ported or tested.
