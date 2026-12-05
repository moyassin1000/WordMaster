# Optional self-hosted services (not enabled)
No deployment, API account, model download, or paid resource has been created. The Android APK works in guest mode without this server. This is a development integration, not a security-audited production service.

1. Use a separate dedicated WordMaster Supabase project only if you elect to provision one. Apply the existing backend/setup.sql after review. Test RLS with two accounts; the project must have no other application data. Never expose the service-role key.
2. On your own machine, optionally install Ollama and obtain a model whose license allows your intended commercial use. Do not use cloud or paid model providers. The inference service should listen only on 127.0.0.1:11434. Model quality and hardware capacity are your responsibility.
3. Run Python 3.11+ in backend/selfhost. Environment variables:
   - WM_SUPABASE_URL and WM_SUPABASE_PUBLISHABLE_KEY for caller validation
   - WM_ENABLE_AI=1 and WM_OLLAMA_MODEL=<installed model name> to enable tutor (5 requests/day/user; off otherwise)
   - WM_ENABLE_ADMIN=1 to enable /admin. Mark a trusted WordMaster administrator in Supabase app_metadata.wordmaster_admin=true using the secure dashboard; never let clients assign it.
   - WM_ENABLE_DELETE=1 and WM_SUPABASE_SERVICE_ROLE_KEY for account deletion. Enable only on a dedicated project, after verifying cascade cleanup, refresh-token revocation, short JWT expiry, and account deletion on a disposable account.
   - WM_DATABASE path to persistent SQLite DB, WM_PORT (defaults to 8765). Keep it private and backed up.
4. Run python3 server.py. The server listens on 127.0.0.1 only. If exposing to mobile devices, put a TLS reverse proxy with rate limits, body/time limits and restricted origin in front of it. Never expose an unauthenticated local Ollama port. Admin access uses Supabase Auth and trusted app_metadata, not user-editable metadata. Review auth/CSRF/revocation and operational security before production.
5. Add public GitHub Actions repository variable WORDMASTER_BACKEND_URL only for your own HTTPS server and public Supabase URL/key variables if desired. Leave absent for a free, offline-first test build. The app verifies HTTPS and does not follow redirects when attaching tokens. Never set service role credentials in Flutter or GitHub repository variables.
6. /admin can add, edit, publish, delete, and export vocabulary. The app can fetch up to 500 published words per language, cache on device and speak them; these supplemental words are not integrated into the core quiz/XP system yet. The editor does not manage users, payments, or push campaigns.
7. Tutor sends only the user's prompt and selected language to the configured server; no cloud AI API is called. Output must be reviewed for accuracy. The backend deliberately does not store prompts. The server calls Supabase Auth only for auth/administration, so do not activate it without an existing approved project.
8. Account deletion removes the verified caller's auth record and cascades cloud progress; local guest progress remains. Public web deletion request flow and production retention policy are still required. Do not use the feature on non-WordMaster accounts.
9. Run python3 -m unittest -v in backend/selfhost. Unit tests do not test actual cloud services or Ollama. Test the Android integration, HTTPS, model downloads, and real two-user authorization before release.

Billing remains off: no Play product IDs, purchases, payments, or service-account access configured. Implement server-side Play Publisher verification, entitlement expiration/revocation, purchase acknowledgement, restore, internal test tracks and license testers before enabling billing. Do not use debug builds to sell subscriptions.
