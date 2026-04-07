# PerfX Platform

PerfX is a multi-portal influencer marketing platform for **perfx.app** with five subdomain applications:

- `crm.perfx.app`
- `influencer.perfx.app`
- `brands.perfx.app`
- `admin.perfx.app`
- `owner.perfx.app`

## Stack

- Frontend: Vanilla HTML/CSS/JS (single file per portal)
- Backend: Node.js + Express (Railway deployment)
- Data/Auth/Storage: Supabase
- Hosting: Netlify

## Project structure

- `portals/crm.html` - CRM portal
- `portals/influencer.html` - Influencer portal
- `portals/brands.html` - Brand manager portal
- `portals/admin.html` - Admin/Finance portal
- `portals/owner.html` - Owner superadmin portal
- `backend/server.js` - Instagram OAuth token exchange endpoint
- `sql/schema.sql` - Supabase schema, constraints, triggers, RLS starter policies

## Deployment notes

1. Add each portal file to a dedicated Netlify site/subdomain.
2. Configure Supabase anon key and URL in each portal file.
3. Deploy `backend/server.js` to Railway with env vars:
   - `APP_ID`
   - `APP_SECRET`
   - `INSTAGRAM_TOKEN_URL` (optional override)
   - `PORT`
4. Set Instagram app redirect URIs per portal.

