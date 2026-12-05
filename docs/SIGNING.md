# Stable Android signing — one-time owner setup

This project uses a dedicated PKCS12 release key (alias wordmaster), not the ephemeral debug key. Never generate a new key in CI. The package stays com.moyassin1000.wordmaster. Keep the same certificate and increase versionCode for every Play upload.

**Before setup:** if WordMaster already has a release/upload key or is registered in Play Console, recover that original key and verify the registered certificate. Do not generate a replacement without checking Play Console. The setup script is for the first production key (or retrying the exact same local key).

Windows:
1. Install JDK 21 and GitHub CLI if missing. Sign in as moyassin1000. Run tools/setup_signing.ps1 locally (PowerShell -NoProfile -ExecutionPolicy Bypass -File .\setup_signing.ps1).
2. Script prompts for a strong password, generates the key once under %USERPROFILE%\WordMaster-Signing-PRIVATE (or reuses it), uploads an encrypted GitHub Actions secret through gh, and pins the public certificate SHA256 in a repository variable. It refuses to overwrite an existing secret or mismatched key.
3. Store the .p12 securely offline with a separate password-manager entry. Back up the original file. Never commit it, share it in chat, or include it in artifacts.
4. Run Actions > Signed Android release > Run workflow on main if not triggered automatically. Subsequent main pushes use the same stored key. The build checks the certificate before building and validates both APK and AAB after signing. Missing secret skips signing; mismatched fingerprint fails. No debug-key fallback in signed workflow.
5. The signed APK is published to Releases as a prerelease, and the signed AAB is in the signed workflow artifact. Test both on actual devices/Play internal track before production. Test ads only; cloud, billing and AI are not configured. Other Play requirements (target SDK, account verification, privacy, content policy, testing and review) still apply.

Play App Signing: for an identical certificate on independently installed APKs and Play-delivered APKs, provide your own original app signing key in the initial Play App Signing setup (secure PEPK export as directed by Play Console). If Google generates a different app signing key, the uploaded AAB is signed by the upload key but Play-delivered APKs use Google's app-signing certificate. Those APKs cannot update a sideloaded APK signed with a different certificate. A separate upload key is recommended by Google; if choosing that arrangement, use the Play internal testing track for compatible installations. Never disclose the private key to anyone except the official Play secure import mechanism.

Build 12 used a debug signature. First migration to release signing may require exporting local progress in settings and uninstalling the debug build before installing the signed release. Never delete user data without backup.

Only the owner can add repository secrets. Do not enable production ads, payments, or paid external services during signing setup.
