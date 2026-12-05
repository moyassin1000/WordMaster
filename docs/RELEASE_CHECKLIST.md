# Release gates
- Pass analyze and unit tests; test launch, offline, TTS voices, quiz, state restoration, device rotation, RTL, font size and accessibility on real Android.
- Review content with native speakers; add independently licensed A1–C2 courses, grammar, dialogues and pronunciation material. Do not market as certification.
- Provision isolated Supabase project; verify RLS across two users and anonymous access, account recovery and deletion, secure session handling, sync conflict handling, cloud backups. No reuse of other apps.
- Configure real AdMob app/unit IDs only after approval; validate UMP privacy options and ad placement. Add server-controlled frequency caps; test-only build cannot earn.
- Implement server-verified Google Play billing and restoration, premium entitlement, AI service with quotas and authenticated backend, privacy-preserving speech/OCR, admin authorization, device-test local reminders (including permission denial, reboot and timezone changes) and the home-screen widget.
- Review privacy notice, Data Safety, target audience and ads disclosures using actual behavior. Add deletion website, terms, support contact, icon and feature graphic.
- Sign release with dedicated upload key stored securely outside public repository. Verify release AAB in Play internal testing. Do not publish development bundle.
