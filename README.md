# Mulligan
A mobile-first daily Canvas golf game built with React and TypeScript. No login UI; guest play works immediately.

## Run
`npm install` then `npm run dev`. `npm run build` creates the static site. `npm test` checks deterministic physics, scoring, penalties, and Eastern midnight/DST behavior.

## Guest mode
Rounds, display names, streaks and scorecards persist in localStorage. One daily attempt is enforced per browser storage, not across devices. Practice uses independent random seeds. No fabricated global rankings or winning scores are shown.

## Connect Supabase
1. Create a Supabase project and enable anonymous sign-ins under Authentication. Enable CAPTCHA/rate limits for public launches as appropriate.
2. Run `supabase/schema.sql` in its SQL editor.
3. Copy `.env.example` to `.env` and provide the project's public URL and anon key. Never put a service-role key in Vite variables.
4. Deploy `submit-round` with the Supabase CLI (`supabase functions deploy submit-round`). The function imports the exact same deterministic engine used in the browser. Ensure the CLI bundles `src/engine.ts` with it. Supabase supplies server-only service-role environment variables.
5. Rebuild/redeploy the frontend.

The server fixes the current Eastern date, verifies the anonymous JWT, replays bounded input logs, rejects changed history, restricts database writes to server code, prevents duplicate daily rounds per anonymous identity and uses optimistic concurrency. Anonymous identities and local device rules can be reset; this cannot establish one human/one attempt. Shot replay prevents forged totals but does not prove a human timed a meter; competitive bot resistance requires additional infrastructure. Weekly/monthly tables aggregate completed rounds and rank by lowest total strokes, then unused mulligans. Round counts are displayed for context.

The site remains fully playable without Supabase; global rankings and private leagues require the configured service. Device history is not yet downloaded from the server on new devices. Font loading has system fallbacks.
