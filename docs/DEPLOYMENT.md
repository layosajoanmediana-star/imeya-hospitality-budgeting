# IMEYA production setup checklist

## Required external accounts
- Supabase project (PostgreSQL, Auth, Realtime)
- GitHub repository
- Vercel project connected to the GitHub repository

## Local setup
1. Install Node.js 20+.
2. Copy `.env.example` to `.env.local` and enter the Supabase Project URL and publishable/publishable key.
3. Run `npm install` then `npm run dev`.
4. In Supabase SQL Editor, run `supabase/migrations/001_imeya_core.sql` followed by `supabase/migrations/002_planning_modules.sql`.
5. Run `supabase/seed_template.sql` after creating the organization. Replace the placeholder organization UUID and create an initial profile linked to an Auth user.
6. Create user accounts in Supabase Authentication; assign organization, role and SBU/department access in the database.

## Vercel
Import the GitHub repository. Add `NEXT_PUBLIC_SUPABASE_URL` and `NEXT_PUBLIC_SUPABASE_PUBLISHABLE_KEY` under Project Settings > Environment Variables, then deploy. Never expose a service-role key to the browser or commit secrets.

## Go-live blockers (must be completed with the business owner)
- Confirm legal entity / organization structure and exact six SBU names/codes.
- Load the approved full Chart of Accounts and USALI mapping, including revenue centers, departmental COS, direct expenses, undistributed expenses, fixed charges, non-operating items, taxes and intercompany pairs.
- Confirm fiscal year, VAT treatment, service charge, management fee, tax assumptions, allocation drivers and approval authority matrix.
- Import validated historical actuals, prior budget and HR/headcount data; reconcile to source ledger.
- Implement and test full monthly budget grid, driver schedule editors, run-rate/LE forecast, payroll/headcount and CapEx schedules, import mapping and exception handling, formatted Excel outputs, complete P&L / RFBM / variance / KPI reports, transaction-matched intercompany eliminations, workflow locks and signed approvals.
- Execute automated tests, RLS penetration tests, backup/restore test, UAT and financial reconciliation signed off by Finance.

This repository is a backend-connected foundation and deployment scaffold, not a certified production finance system. Do not load confidential live financial records until the above go-live blockers are signed off.
