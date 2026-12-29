# BL MANGA WORLD OFFICIAL

A mobile-first starter for an original manga reading and creator-publishing platform.

## Included
- `index.html`: responsive homepage preview with sample placeholder titles, search and genre filter.
- `supabase/schema.sql`: starter database tables and row-level security policies for profiles, manga, chapters and creator payout records.

## Deploy the preview with Vercel
1. Import this GitHub repository into Vercel.
2. Use the repository root as the project root.
3. For this static preview, no build command is required.
4. Deploy. The site will serve `index.html`.

## Connect Supabase
1. Create a Supabase project.
2. Open SQL Editor and run `supabase/schema.sql`.
3. Configure authentication providers and email verification.
4. Configure a private Storage bucket and owner-scoped Storage policies before enabling uploads.
5. Assign the platform admin role only through a trusted server-side process using Auth app_metadata. Never expose a service_role key in frontend code.

## Important status
This is an initial frontend + database-schema scaffold, not a complete production platform. Sign-in, creator uploads, moderation, admin dashboard, analytics, payout approval and payment execution are not yet implemented. The homepage uses placeholder sample manga cards.

Creator email and UPI information must remain private and accessible only to the account owner and explicitly authorised administrators. Collect payout details only with clear creator consent, protect them with server-side access controls, and do not display them publicly. Payout status should only be marked paid after the transfer has actually been completed and verified.

Only publish manga and images you own or have permission to distribute. Before launch, test authentication, database policies, storage policies, moderation, backups and security with an experienced adult/administrator.
