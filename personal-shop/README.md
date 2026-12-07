# PRAVEEN PHARMA SHOP

Private inventory app in `personal-shop/`. It is a separate static app and does not replace the public brochure or admin pages.

## Features
- Owner-only Supabase Auth login (fixed owner UUID enforced in the app and database RLS).
- Smart dashboard: total, available, low-stock and out-of-stock counts.
- Expiry view: expired items and items expiring within six months.
- Stock history recorded automatically when quantity changes.
- Category filters and category overview.
- Medicine catalogue sync from `public.medicines` into the private inventory.
- General items stay private to this shop.

## Database
Migration: `supabase/personal-shop.sql`.

The migration creates:
- `public.personal_shop_items`
- `public.personal_shop_stock_history`

It imports all existing medicine rows (76 at setup time) and installs a trigger so future medicine inserts/updates sync their product details, category, image and company to the private shop. It deliberately does not copy public brochure stock or expose the private stock quantity to the public catalogue.

Adding a medicine from this app creates a medicine row with `public_approved = false`; it is not automatically published to the public brochure. The admin still controls company assignment and brochure approval. General items remain only in the private shop.

## Deploy as a separate Cloudflare Pages project
Use the existing GitHub repository but create a **new** Cloudflare Pages project:
- Repository: `prasadvavilala7-code/PRAVEEN-PHARMA-`
- Production branch: `main`
- Build command: leave blank
- Build output directory: `personal-shop`
- Root directory: `/`

This keeps the current PRAVEEN PHARMA site deployment unchanged. The generated `*.pages.dev` address will belong to the new Pages project.

## Login
Use the same owner account already configured for PRAVEEN PHARMA Admin. No signup route is included. The database policies only allow the configured owner UUID.

## Notes
- The Supabase publishable key in the browser is intended for client use; no service-role or secret key is present.
- Stock quantities and stock history are separate from the public medicines table.
- To install on Android, open the deployed URL in Chrome and choose **Add to Home screen** / **Install app**.
