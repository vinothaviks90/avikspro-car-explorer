# Signing — AviksPro Car Explorer

This app is signed from its **first build** with a dedicated permanent
keystore, so every future update installs over the previous version without
"App not installed" errors and without losing app data.

| Item | Value |
|---|---|
| Keystore | `~/workspace/tools/aviksprocarexplorer.jks` (kept OUTSIDE the repo) |
| Alias | `carexplorer` |
| Credentials | `~/workspace/tools/aviksprocarexplorer-signing.properties` (same folder) |
| Algorithm | RSA 2048, validity 10,000 days |
| Wired in | `android/app/build.gradle.kts` → signing config `stable`, used by both debug and release build types |

Rules:

1. **Never lose the keystore or its password.** If they are lost, no future
   update can ever be installed over v1.0.0 — the app would have to be
   uninstalled (data lost) and reinstalled. Back both files up somewhere
   safe (e.g. a password manager + an encrypted drive copy).
2. **Never share the keystore** outside the build machine / owner.
3. If the properties file is missing, Gradle falls back to the debug key so
   the project still compiles — but such a build must NOT be distributed:
   it cannot update the properly signed install.
4. For Google Play, this same keystore can be enrolled as the upload key.
