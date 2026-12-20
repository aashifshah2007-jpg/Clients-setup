# Frontend reusable

This branch contains the reusable storefront and admin interface extracted from CHHALA.

## Source of truth for the reference implementation

- Repository: https://github.com/aashifshah2007-jpg/Chhala-frontend-
- Reference branch: `refactor/client-setup-and-project-structure`
- Reference commit: `bf0976d45459a5460a2cfdf7aff8bcd6bb0023ff`

## Required preservation

The reusable frontend must retain every current customer-facing and admin feature, including storefront pages, product catalogue and detail views, cart, checkout, order submission, reviews, lookbook, hero slider, animations, responsive behaviour, admin authentication, product and inventory management, orders, review moderation, sales analytics, storefront CMS, and media uploads.

Do not delete or simplify a feature while reorganizing. First preserve and inventory the source, then move code into clearly named modules with compatibility entry points.

## Design separation

All visual tokens, layouts, component styling, responsive rules, and motion styles belong in a dedicated design layer. Business logic and data access must not be embedded in CSS or visual-only components.

## Client values

Client-specific branding, contact details, URLs, public Supabase settings, and optional integrations must be empty placeholders or loaded from the client configuration. Never include private keys.

## Completion checks

- The empty storefront renders cleanly without sample client products or broken images.
- Admin layout and all existing controls remain available.
- Theme changes can be made in the design layer without changing order, auth, catalogue, or API logic.
- All routes and interactions have regression coverage.
