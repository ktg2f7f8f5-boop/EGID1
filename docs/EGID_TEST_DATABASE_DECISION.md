# EGID1 — EGID Test Baseline

**Status:** Initial isolated development baseline  
**Git repository:** `ktg2f7f8f5-boop/EGID1`  
**Working branch:** `egid-test`  
**Protected baseline:** `main` — do not modify or deploy from this branch during the test work  
**Selected Supabase project:** `EGID1` (`xebwpfchmobkkhokuslr`)  
**Database region:** `eu-west-1`  
**Database engine:** PostgreSQL 17  
**Decision:** Use the existing EGID1 Supabase project as the integration target for the EGID1 frontend. Do not use the paused Supabase project named EGID (`choxhsyjgnbugyhriwbm`) or the narrower EGID0 project (`pijmlbzwbwldsqdsgrsx`) as the primary backend for this work.

## Why this database

The inspected EGID1 project has the broadest schema matching the full EGID operating model: identity and roles, organizations, industrial assets and zones, opportunities, services and service requests, workflow templates and project execution, documents and contracts, budgets and financial transactions, invoices, payments, commissions, communications, notifications, audit logs, GIS layers/parcels/vertices, industrial taxonomy, and brokerage cases/offers/deals/mandates/commissions.

The EGID0 project is active but has a smaller schema focused on profiles, industrial properties, opportunities, projects, services, bookings, and a basic brokerage pipeline. Its table listing also reports `public.spatial_ref_sys` with RLS disabled; do not expose this table through the client API. It is not selected as the primary database.

The older Supabase project named EGID is currently INACTIVE and could not be inspected; it is not selected.

## Important integration discrepancy

The deployed EGID1 frontend's inspected `index.html` contains a Supabase project URL/ref different from the selected project ref. The frontend must be updated on this branch to use the selected EGID1 project's public project URL and publishable/anon client key only after the correct project API settings and key are confirmed. Never place a service-role or secret key in browser code. Do not guess or fabricate credentials.

The currently deployed frontend's legacy entities (for example `experts`, `categories`, `blocks`, `bookings`, `applications`, `b2b_requests`, `inquiries`, and `settings`) do not directly match the selected EGID1 schema. Build an explicit compatibility mapping/adaptor and migrations; do not rename or drop existing production tables merely to satisfy the old frontend.

## Branch rules

- All implementation and schema work for this initiative stays on `egid-test`.
- Do not push changes to `main`, publish a deployment, merge, or alter the live GitHub Pages site.
- Do not delete, truncate, or overwrite existing Supabase data.
- Use additive, reversible migrations and test data only.
- No production payment processing or real customer data in the test environment.

## Integration work plan

1. Capture and compare the current frontend data contract with the selected Supabase schema.
2. Verify Supabase URL, API exposure/grants, Auth settings, Storage buckets and policies, RLS policies, views, RPC functions, and security/performance advisors.
3. Define a compatibility layer for the current Expert Broker-style frontend:
   - expert profiles and specialties -> approved expert/service taxonomy;
   - availability and bookings -> meetings/booking workflow with server-side conflict prevention;
   - inquiries and B2B requests -> opportunity interests, service requests, and brokerage cases;
   - settings/categories -> approved service categories, services, and controlled system settings.
4. Preserve the complete EGID domain model: industrial assets, GIS/parcels, opportunities, curated brokerage, projects, suppliers/providers, services, experts, documents, finance, commissions, notifications, and audit.
5. Move privileged operations (approval, settlement, commission calculation, role changes, booking conflict checks) behind trusted database functions or server-side operations with explicit authorization.
6. Add bilingual content and media catalog; use Storage with size/type limits and role-scoped policies.
7. Run functional, tenant-isolation, role, RLS, storage, booking concurrency, financial integrity, and recovery tests.
8. Publish a separate preview only after the test environment passes its acceptance gates; obtain explicit approval before production cutover.

## Initial database inspection (2026-12-16)

- Selected EGID1 project status: ACTIVE_HEALTHY.
- PostgreSQL 17; region eu-west-1.
- Inspected public schema includes the modules listed above; all listed application tables reported RLS enabled.
- The Supabase table inventory is not, by itself, proof that every policy is correct. Policy-level review and authenticated/anonymous negative tests remain mandatory.
- No schema changes or data migrations have been applied by this baseline commit.
