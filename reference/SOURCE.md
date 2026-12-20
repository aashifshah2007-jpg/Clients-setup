# Supabase source references

Frontend repository: https://github.com/aashifshah2007-jpg/Chhala-frontend- (branch `refactor/client-setup-and-project-structure`, commit `bf0976d45459a5460a2cfdf7aff8bcd6bb0023ff`)

Backend repository: https://github.com/aashifshah2007-jpg/Chhala-backend (branch `refactor/client-setup-and-project-structure`, commit `96027eee6166341345cb747d7c8a681a4d875dc7`)

These are the contracts to inspect for database and RPC requirements. Existing CHHALA SQL files include `supabase/schema.sql`, `supabase/chhala-admin-migration.sql`, and `supabase/chhala-manifest-catalogue.sql` in the frontend repository, plus backend migrations. Preserve all of them as source references while designing a clean fresh-install sequence.