# WordMaster one-time signing setup. Run locally, never in a shared terminal.
$ErrorActionPreference = 'Stop'
$repo = 'moyassin1000/WordMaster'
$folder = Join-Path $env:USERPROFILE 'WordMaster-Signing-PRIVATE'
$key = Join-Path $folder 'wordmaster-release.p12'
$cert = Join-Path $folder 'wordmaster-certificate.der'
$gh = Get-Command gh -ErrorAction SilentlyContinue
if (-not $gh) { throw 'Install GitHub CLI first: winget install --id GitHub.cli -e . Then reopen PowerShell.' }
$kt = Get-Command keytool -ErrorAction SilentlyContinue
if ($kt) { $keytool = $kt.Source }
elseif ($env:JAVA_HOME -and (Test-Path "$env:JAVA_HOME\bin\keytool.exe")) { $keytool = "$env:JAVA_HOME\bin\keytool.exe" }
elseif (Test-Path "$env:ProgramFiles\Android\Android Studio\jbr\bin\keytool.exe") { $keytool = "$env:ProgramFiles\Android\Android Studio\jbr\bin\keytool.exe" }
else { throw 'Install Java JDK 21: winget install --id EclipseAdoptium.Temurin.21.JDK -e . Then reopen PowerShell.' }
& gh auth status --hostname github.com
if ($LASTEXITCODE -ne 0) { & gh auth login --hostname github.com --web; if ($LASTEXITCODE -ne 0) { throw 'GitHub login failed' } }
$login = & gh api user --jq .login
if ($LASTEXITCODE -ne 0 -or $login -ne 'moyassin1000') { throw 'Sign in with GitHub account moyassin1000 first.' }
$secretNames = & gh secret list --repo $repo --json name --jq '.[].name'
if ($LASTEXITCODE -ne 0) { throw 'Cannot inspect repository secrets; no key generated.' }
$variables = & gh variable list --repo $repo --json name,value
if ($LASTEXITCODE -ne 0) { throw 'Cannot inspect fingerprint variable; no key generated.' }
$pin = @($variables | ConvertFrom-Json | Where-Object { $_.name -eq 'WORDMASTER_SIGNING_SHA256' })
if ($secretNames -contains 'WORDMASTER_SIGNING_BUNDLE') {
    if ($pin.Count -ne 1) { throw 'Signing secret exists but fingerprint is missing. Restore the original fingerprint, never rotate the key automatically.' }
    Write-Host 'Existing signing secret and fingerprint found. Nothing was overwritten.'
    Write-Host 'Use GitHub Actions > Signed Android release > Run workflow on main.'
    return
}
if (!(Test-Path $key)) {
    if ($pin.Count -gt 0) { throw 'A fingerprint already exists. Restore the ORIGINAL wordmaster-release.p12 from backup.' }
    Write-Host 'Only create a NEW key if WordMaster has never had a production signing/upload key.'
    Write-Host 'If already registered or published in Play Console, stop and import the original key.'
    if ((Read-Host 'Type NEW to confirm this is the first production key') -cne 'NEW') { return }
}
New-Item -ItemType Directory -Path $folder -Force | Out-Null
Write-Host 'Choose a password with at least 16 characters (A-Z, a-z, 0-9, _ or -). Save it securely in your password manager.'
$secure = Read-Host 'Keystore password' -AsSecureString
$ptr = [Runtime.InteropServices.Marshal]::SecureStringToBSTR($secure)
try { $password = [Runtime.InteropServices.Marshal]::PtrToStringBSTR($ptr) }
finally { [Runtime.InteropServices.Marshal]::ZeroFreeBSTR($ptr) }
if ($password -cnotmatch '^[A-Za-z0-9_-]{16,128}$') { throw 'Password must be 16-128 allowed characters.' }
$env:WM_SIGN_PASSWORD = $password
try {
    if (!(Test-Path $key)) {
        & $keytool -genkeypair -alias wordmaster -keyalg RSA -keysize 3072 -validity 36500 -storetype PKCS12 -keystore $key -storepass:env WM_SIGN_PASSWORD -keypass:env WM_SIGN_PASSWORD -dname 'CN=WordMaster, O=WordMaster, C=EG' -noprompt
        if ($LASTEXITCODE -ne 0) { throw 'Key generation failed. Do not delete any existing key.' }
    }
    & $keytool -exportcert -alias wordmaster -storetype PKCS12 -keystore $key -storepass:env WM_SIGN_PASSWORD -file $cert
    if ($LASTEXITCODE -ne 0) { throw 'Cannot open original keystore.' }
    $sha = (Get-FileHash -Path $cert -Algorithm SHA256).Hash.ToLowerInvariant()
    if ($pin.Count -gt 0 -and $pin[0].value.ToLowerInvariant() -ne $sha) { throw 'Certificate differs from pinned fingerprint. Refusing replacement.' }
    if ($pin.Count -eq 0) {
        & gh variable set WORDMASTER_SIGNING_SHA256 --repo $repo --body $sha
        if ($LASTEXITCODE -ne 0) { throw 'Fingerprint configuration failed.' }
    }
    $json = @{keystore=[Convert]::ToBase64String([IO.File]::ReadAllBytes($key));password=$password} | ConvertTo-Json -Compress
    $json | & gh secret set WORDMASTER_SIGNING_BUNDLE --repo $repo
    if ($LASTEXITCODE -ne 0) { throw 'Secret upload failed. Keep original local key and retry setup.' }
    Write-Host "Configured signing certificate: $sha"
    Write-Host "IMPORTANT: back up $key privately and save its password separately. Never upload it to the repository."
    & gh workflow run signed-android.yml --repo $repo --ref main
    if ($LASTEXITCODE -ne 0) { Write-Host 'Key configured; start Signed Android release manually from Actions.' }
    else { Write-Host 'Signed release requested. Check GitHub Actions for verification.' }
}
finally {
    Remove-Item Env:WM_SIGN_PASSWORD -ErrorAction SilentlyContinue
    $password = $null
    $json = $null
}
