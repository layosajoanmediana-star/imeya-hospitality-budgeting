# IMEYA Hospitality Budgeting System

Branded Next.js + Supabase application foundation for multi-SBU hospitality budgeting, forecasting, USALI-style reporting and consolidation. The supplied rose-gold / neon-pink IMEYA finance emblem is used for the sign-in screen, workspace branding and favicon.

## Included in this build
- 2026–2030 fiscal-year selector
- Supabase email/password authentication scaffold and realtime budget-entry subscription
- SBU portfolio for Hotel, Commissary, Laundry, Dormtel, Restaurant and Cafe
- Monthly budget input grid with Original Budget / Latest Estimate / Actual selector and CSV export
- Revenue-driver calculator for Rooms/Dormtel, F&B, Laundry, Commissary and Banquet
- USALI-style P&L calculation: Revenue, COS, Gross Profit, Direct Opex, GOP, Undistributed, EBITDA, Fixed Charges, EBIT, Non-Operating, EBT and EAT
- Multi-year inflation / wage / utilities forecast preview
- Actual-vs-budget variance module placeholder (activates after validated actuals and mappings are imported)
- Headcount and payroll planning calculator
- CapEx schedule entry
- CSV import preview/staging screen
- Multi-SBU consolidation view placeholder and intercompany control notes
- Five-stage Set Up → Refresh → Build → Review → Release checklist
- PostgreSQL schema with RLS, budget audit trail, row versioning, realtime publication, intercompany transaction structure, import batches, payroll and CapEx planning, import mappings and cell-lock records

## Important completion status
This is a functional planning workspace and production-oriented foundation, **not a fully commissioned finance platform**. The monthly grid, driver form, payroll estimate, CapEx entry and workflow checklist currently operate as browser-session planning tools; they are not yet written to Supabase. Budget-entry read/realtime connection and secure authentication scaffold are included. The import screen previews CSV files but does not post ledger entries. The P&L operates on amounts entered into the planning grid and uses a clearly labeled 25% tax placeholder. Consolidation and variance screens await validated, mapped source data. Do not use placeholder assumptions or demonstration amounts as company actuals.

Before go-live, Finance must approve the legal entity / organization, six SBU codes, complete Chart of Accounts and USALI mapping, tax/VAT/service-charge rules, fiscal calendar, cost allocations, headcount/payroll source, CapEx approval limits, intercompany counterparties, approval authority matrix and all historical source data. Complete end-to-end persistence, formatted XLSX export, transaction matching/elimination, cell-lock enforcement, workflow signatures, automated tests, RLS/security testing, backup/restore and Finance UAT before using live confidential financial records.

## Setup
1. Create a Supabase project.
2. Copy `.env.example` to `.env.local`; set `NEXT_PUBLIC_SUPABASE_URL` and `NEXT_PUBLIC_SUPABASE_PUBLISHABLE_KEY` (or publishable key).
3. In Supabase SQL Editor, run `supabase/migrations/001_imeya_core.sql`, then `supabase/migrations/002_planning_modules.sql`.
4. Create the organization, authorized Auth user, profile, SBU registry, access rows, approved Chart of Accounts and budget versions. The sample seed is a template; replace its placeholder organization UUID.
5. Install Node.js 20+, run `npm install`, then `npm run dev`.
6. For Vercel, import the GitHub repository and add the same two public environment variables in Project Settings → Environment Variables. Never expose a Supabase service-role key in browser code or commit secrets.

## Required configuration
See `.env.example` and `docs/DEPLOYMENT.md`. A Supabase account/project has not been connected in this build; authentication and shared persistence will not work until configured.
