# Frontend reusable

This branch is the target for the reusable storefront and admin interface extracted from CHHALA.

## Current status

The branch currently contains the extraction specification in [CHHALA_BASELINE_AND_EXTRACTION.md](CHHALA_BASELINE_AND_EXTRACTION.md), but it is **not yet a runnable extracted frontend**. Do not deploy this branch as an application.

## Current source of truth

- Repository: https://github.com/aashifshah2007-jpg/Chhala-frontend-
- Branch: `main`
- Audited commit: `ecd4d30d0df141e0b1fd04802a60ec2d50a32886`

The older reference branch/commit previously listed here is not the current baseline.

## Preserve

Storefront pages, catalogue/product detail, search/filter/sort, cart, COD/bank checkout and proof preparation, reviews, lookbook/editorial pages, motion/hero, responsive styles, admin auth, dashboard, orders, products/media, inventory, review moderation, sales analytics and storefront CMS.

## Separation

Move client name, copy, theme, contact details, URLs, public Supabase settings, bucket names and feature flags into validated client configuration. Keep business logic independent from theme and content. Never include service-role or other secret keys in browser assets.

## Completion gates

See the extraction document for the full feature inventory, security requirements and regression gates. The actual modules and automated tests still need to be ported before this branch can be called reusable.
