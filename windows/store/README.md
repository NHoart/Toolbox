# Microsoft Store

The Store version is an **additional** way to install the app. DMG and EXE stay
unchanged; the Store version uses the same sync engine and the same local data.

## Status

**Live in the Store:** Toolbox 3.7.8 is live in the Microsoft Store since
3 December 2026. Submission 7 (`1152921505702585880`) passed certification the
same day and the catalog serves
`NHoartApps.ToolboxforWindows_3.7.8.0_x64__3k56c0689t70p`.

- Store page: <https://apps.microsoft.com/detail/9P4FPTHZHVJD>
- Package: `Toolbox-3.7.8.appx`, version `3.7.8.0`, x64, 156.1 MB
- Submission 7 passed certification and published 3.7.8 on 3 December 2026
- Developer: **NHoartApps**; copyright: **© 2026 NHoartApps**
- Publisher display name: still `NhoartApps` – see
  [Publisher display name](#publisher-display-name)
- `STORE_URL` is set as a repository variable to the URL above, so the release
  notes of new releases carry the Store row

Newer GitHub releases do not automatically reach the Store; every Store version
needs its own submission (section 6). 3.5.0 and 3.6.1 were deliberately not
submitted.

**3.7.8 is published:** Toolbox 3.7.8 was released on 3 December 2026. The
AppX was validated and submitted as Submission 7 on the same day; certification
passed and the Store published it that day.

- Package: `Toolbox-3.7.8.appx`, version `3.7.8.0`, x64, 156.1 MB
- SHA256: `e32d6df16048e28449ba5a625e59c5eeae6607f7236a336ede9d422c99d4e8ef`
- Workflow run `47130887161` from the `v3.7.8` tag (commit `49c668c`),
  3 Dec 2026
- Content: corrects the developer and copyright details to NHoartApps; no
  functional changes
- Artifact: `Toolbox-appx` from run `47130887161`, checked against
  `SHA256SUMS.txt`

**3.7.7 is published:** Toolbox 3.7.7 was released on 3 December 2026 and
published by the Store the same day after passing certification.

- Package: `Toolbox-3.7.7.appx`, version `3.7.7.0`, x64, 156.2 MB
- SHA256: `42970e4dfa4873ff41c9b7b8b623d3961d17ae9fcbd9f2387fa58731548af0c3`
- Workflow run `47114149334` from the `v3.7.7` tag (commit `336d626`),
  3 Dec 2026
- Content: days without an entry no longer count in the water statistics, the
  day list shows an empty state instead of 30 rows with 0 ml, and French shows
  “0 sur 0 jour” instead of “0 sur 0 jours”
- Store screenshots re-rendered for 3.7.7 and recorded in a capture manifest;
  only the French history image changed
- Superseded by 3.7.8, which corrects the developer and copyright details
- Artifact: `Toolbox-appx` from run `47114149334`, checked against
  `SHA256SUMS.txt`

**3.7.6 was built but never submitted:** `Toolbox-3.7.6.appx` (version
`3.7.6.0`, SHA256
`fb4992ed975bc672ae5cad4feb2b732c8b5d516992a335b68ac158d8493b9176`) came from
run `47000294108` at the `v3.7.6` tag (commit `827fb8a`) and is superseded by
3.7.7.

**Submission 5 (`1152921505702542254`, 3.7.5) is published:** submitted on
29 November 2026 with the texts below in all four listings and published the
same day. Toolbox 3.7.5 was released on 28 November 2026 and its AppX is built
and verified:

- Package: `Toolbox-3.7.5.appx`, version `3.7.5.0`, x64, 156.2 MB
- SHA256: `4190fc136a5291c2b4e56cc2dc0fa5f3cbd97ff5294cfd86f23a1f4088e6b85b`
- Workflow run `46139026803` from the `v3.7.5` tag (commit `6f2f59e`), 28 Nov 2026
- Content: the counter value and the automatic counting speed have separate
  change times, so a speed-only change no longer overwrites a newer value from
  another device; water logged from the widget or via Siri reaches the other
  devices immediately while the app is running
- Artifact: `Toolbox-appx` from run `46139026803`, checked against
  `SHA256SUMS.txt`

**Submission 4 (`1152921505702465324`, 3.7.3) was live until 29 November 2026:**
`Toolbox-3.7.3.appx` (version `3.7.3.0`, x64, SHA256
`4fb97cb4368328304efdc7d0e4ea7921632cbba0d8612250ce96dc0b0db6c756`) was built
from commit `ab5c0f5` by run `44847964079` on 21 Nov 2026. It contains the brand
header and the Store Settings change.

**3.7.4 was never submitted.** `Toolbox-3.7.4.appx` (version `3.7.4.0`, x64,
SHA256 `b667707c43085a9c8d29369ff30a9a72bfd3a7960f07c54b06e021ac92677c1e`) was
built from the `v3.7.4` tag by run `46014096867` on 27 Nov 2026, but 3.7.5
supersedes it.

### Partner Center

| Field | Value |
| --- | --- |
| Product ID | `9P4FPTHZHVJD` |
| Submission ID | `1152921505702585880` (Submission 7) |
| Product name | Toolbox for Windows |
| Status | published 3 Dec 2026 (Submission 7); 3.7.8 live |
| Package | `Toolbox-3.7.8.appx` – validated and published |
| Package version | `3.7.8.0`, x64 |
| Device family | Windows 10/11 Desktop, at least `10.0.17763.0` |
| Submission last changed | 3 December 2026 |
| Publication | live since 3 December 2026 |
| Age ratings | USK 0, PEGI 3, ESRB Everyone, IARC 3+, Microsoft Store 3+ |

### Publisher display name

The Store page uses two different names:

- **Developer** and **copyright** come from the listing (`devStudio` and
  `copyright`). 3.7.8 sets both to `NHoartApps`.
- The **publisher** line is expected to come from the account-wide **Publisher
  display name** under **Account settings → Legal info → Developer → Contact
  info → Publisher name**. It is still `NhoartApps`, the account's current
  registered name.

Changing that field does not affect the package identity:
`Package/Identity/Name` (`NhoartApps.ToolboxforWindows` in Partner Center; the
manifest uses `NHoartApps.ToolboxforWindows`, compared case-insensitively),
`Package/Identity/Publisher`
(`CN=4C6F0CE5-5A19-4199-945D-0218158D3762`) and the package family name
(`NhoartApps.ToolboxforWindows_3k56c0689t70p`) are permanent, and the Windows
publisher ID `NhoartApps` cannot be renamed. The display name is account-wide,
so every product of the account shows it; the account lists exactly one
product (Toolbox for Windows).

**Blocked in self-service (3 December 2026):** Partner Center rejects the
case-only change with “This company name is not available.” The availability
check compares case-insensitively, so the likely cause is a collision with the
account's own registered name; unrelated new names pass. A two-step rename via
a temporary unique name could work in principle but needs two reviews and shows
a different name in between. The practical route is a Microsoft Store developer
support request, which can also confirm that the storefront reads the display
name and whether the name is held elsewhere. Microsoft reviews profile changes
before they appear on the Store page; review can take several business days.
Nothing has been changed in Partner Center.

**Support intake (verified 3 December 2026):** after signing in at
<https://engagecenter.microsoft.com>, open **Support → Hilfe und Support**
(English UI: Help + Support); the page renders the intake form with product
`Windows Apps & Games` preselected and a problem type required. If the blade
stays blank, reload the page or sign in again from the support link. Microsoft
documents the remaining steps as a Support AI Assistant conversation that ends
in **Create support request**; the case is then listed under
**Fälle verwalten**.

**After approval:** no rebuild is required, because the 3.7.8 package already
carries `Properties/PublisherDisplayName` `NHoartApps` (verified in the
manifest; Partner Center's Product identity page shows the account's reserved
value there). Partner Center warns that a name change needs a new package and
submission, so publish the next submission (section 6) if the Store page has
not picked up the name. If an upload is rejected for a publisher-display-name
mismatch while the review is pending, wait for the approval instead of
rebuilding.

Suggested support request (English):

> Please correct the publisher display name of seller ID `97355160` from
> “NhoartApps” to “NHoartApps” – only the capitalization of the second letter
> changes. The Windows publisher ID must stay `NhoartApps` and the package
> identity must not change. The Partner Center publisher-name check reports
> “This company name is not available” although the name differs from the
> account's registered name only in capitalization. Please also confirm that
> the Microsoft Store page (product `9P4FPTHZHVJD`) shows the new name.

Case number: _none yet_ – replace with the number from **Fälle verwalten**
after submitting.

### AppX builds

| Version | Package | Workflow run | SHA256 |
| --- | --- | --- | --- |
| 3.7.8 | `Toolbox-3.7.8.appx`, `3.7.8.0` | `47130887161` (3 Dec 2026) | `e32d6df16048e28449ba5a625e59c5eeae6607f7236a336ede9d422c99d4e8ef` |
| 3.7.7 | `Toolbox-3.7.7.appx`, `3.7.7.0` | `47114149334` (3 Dec 2026) | `42970e4dfa4873ff41c9b7b8b623d3961d17ae9fcbd9f2387fa58731548af0c3` |
| 3.7.6 | `Toolbox-3.7.6.appx`, `3.7.6.0` | `47000294108` (3 Dec 2026) | `fb4992ed975bc672ae5cad4feb2b732c8b5d516992a335b68ac158d8493b9176` |
| 3.7.5 | `Toolbox-3.7.5.appx`, `3.7.5.0` | `46139026803` (28 Nov 2026) | `4190fc136a5291c2b4e56cc2dc0fa5f3cbd97ff5294cfd86f23a1f4088e6b85b` |
| 3.7.4 | `Toolbox-3.7.4.appx`, `3.7.4.0` | `46014096867` (27 Nov 2026) | `b667707c43085a9c8d29369ff30a9a72bfd3a7960f07c54b06e021ac92677c1e` |
| 3.7.3 | `Toolbox-3.7.3.appx`, `3.7.3.0` | `44847964079` (21 Nov 2026) | `4fb97cb4368328304efdc7d0e4ea7921632cbba0d8612250ce96dc0b0db6c756` |
| 3.7.2 | `Toolbox-3.7.2.appx`, `3.7.2.0` | `44573892233` (19 Nov 2026) | – |

The `v3.7.1` artifact predates the Settings change and must not be reused;
`Toolbox-3.7.2.appx` predates the brand header.

### Remaining Store work

Remaining:

1. Submit the publisher-name support request from the account owner's session
   (see [Publisher display name](#publisher-display-name)), record the case
   number in this file, and re-check the Store page after Microsoft applies it.
   Nothing has been submitted yet.

### History

| Date | Event |
| --- | --- |
| 16 Nov 2026 | `Toolbox-3.4.0.appx` validated and submitted |
| 17 Nov 2026 | 3.4.0 certified and published |
| 18 Nov 2026 | 3.6.0 certified and published |
| 19 Nov 2026 | Submission 3 resubmitted with `Toolbox-3.7.2.appx` |
| 20 Nov 2026 | Submission 3 rejected under 10.1.1.3 (screenshots from the Mac app) |
| 21 Nov 2026 | Windows-rendered screenshots uploaded; Submission 3 passed certification and 3.7.2 published |
| 21 Nov 2026 | `Toolbox-3.7.3.appx` built from `ab5c0f5`; Submission 4 (`1152921505702465324`) submitted |
| 27 Nov 2026 | `Toolbox-3.7.4.appx` built from `v3.7.4` (run `46014096867`); never submitted |
| 28 Nov 2026 | 3.7.5 released; `Toolbox-3.7.5.appx` built (run `46139026803`, checksum verified) |
| 29 Nov 2026 | Submission 4 (3.7.3) confirmed live; Submission 5 (`1152921505702542254`) submitted with `Toolbox-3.7.5.appx` and in certification |
| 29 Nov 2026 | Submission 5 passed certification and 3.7.5 published |
| 3 Dec 2026 | 3.7.6 released; `Toolbox-3.7.6.appx` built (run `47000294108`, checksum verified); history screenshots re-rendered |
| 3 Dec 2026 | 3.7.7 released; `Toolbox-3.7.7.appx` built (run `47114149334`, checksum verified); French history screenshot and capture manifest updated |
| 3 Dec 2026 | Submission 6 (`1152921505702585213`) submitted with `Toolbox-3.7.7.appx`; package validated, all four listings updated |
| 3 Dec 2026 | Submission 6 passed certification and 3.7.7 published |
| 3 Dec 2026 | 3.7.8 released; `Toolbox-3.7.8.appx` built (run `47130887161`, checksum verified); Submission 7 (`1152921505702585880`) submitted with corrected NHoartApps developer and copyright details |
| 3 Dec 2026 | Submission 7 passed certification and 3.7.8 published; the catalog serves `NHoartApps.ToolboxforWindows_3.7.8.0_x64__3k56c0689t70p`, the Store page credits NHoartApps as developer and copyright holder |

### Checks performed

- GitHub Actions runs `44847964079`, `46014096867` and `46139026803`: **success**
- `npm test`: **45/45 passed** for 3.7.3, 52/52 on Windows for 3.7.5
- AppX SHA256 matches `SHA256SUMS.txt` (3.7.4, 3.7.5)
- Manifests checked: identity `NHoartApps.ToolboxforWindows`, x64, four
  languages with `en-US` first
- AppX contents checked for 3.7.3: `brand-tagline` present, `updateCard` hidden
- Partner Center for 3.7.3: package **Validated**, languages supported in
  packages **Updated**
- Partner Center for 3.7.5 (29 Nov 2026): package **Validated** (`runFullTrust`
  approval warning, as in earlier submissions), all four listings updated
  (534/435/555/521 characters), Submission 5 **published**; the Store catalog
  serves package version `3.7.5.0`
- Store listings: all four languages complete, six screenshots each
- `STORE_URL` set and included in the 3.7.5 release notes
- GitHub Actions run `47000294108` (3 Dec 2026): **success** for the 3.7.6 AppX
- GitHub Actions run `47130887161` (3 Dec 2026): **success** for the 3.7.8 AppX
- `node scripts/verify-release.js v3.7.8`: **PASS 4/4** (DMG, EXE checksum,
  AppX SHA256 and manifest)
- 3.7.8 EXE/AppX metadata checked: `CompanyName`/`LegalCopyright` contain
  **NHoartApps**, no incorrect personal name
- 3.7.8 AppX manifest (workflow artifact, SHA256 matches):
  `Properties/PublisherDisplayName` is `NHoartApps`, identity
  `NHoartApps.ToolboxforWindows`, x64, version `3.7.8.0`
- AppX 3.7.6 SHA256 matches `SHA256SUMS.txt`; manifest identity
  `NHoartApps.ToolboxforWindows`, version `3.7.6.0`, x64, four languages with
  `en-US` first, capabilities `runFullTrust` and `privateNetworkClientServer`
- `node scripts/verify-release.js v3.7.6`: **PASS** (DMG valid, EXE SHA-512
  matches `latest.yml`, AppX SHA-256 and manifest)
- Store screenshots re-rendered on 3 Dec 2026: 20 of 24 images were
  byte-identical to the accepted set; only the four history images changed
- GitHub Actions runs `47114149142` (macOS DMG), `47114149174` (Windows
  Installer) and `47114149334` (Store AppX): **success** for 3.7.7
- `node scripts/verify-release.js v3.7.7`: **PASS** (DMG valid, EXE SHA-512
  matches `latest.yml`, AppX SHA-256 and manifest)
- AppX 3.7.7 SHA256 matches `SHA256SUMS.txt`; manifest identity
  `NHoartApps.ToolboxforWindows`, version `3.7.7.0`, x64, four languages with
  `en-US` first, capabilities `runFullTrust` and `privateNetworkClientServer`
- 3.7.7 Store screenshots: the checker reports **UP TO DATE** with the capture
  manifest; only `fr/fr-02-history.png` changed (77 pixels, the removed “s”)
- Windows `npm test`: **55/55 passed**; `npm run smoke:sync`: passed
- Partner Center Submission 6 (3 Dec 2026): package **Validated**, all four
  package languages **Updated**, all four Store listings **Updated** with the
  3.7.7 texts (391/436/398/435 characters); the French screenshots were
  replaced (the other 23 images were byte-identical); submission **published**
  on 3 December 2026 (`runFullTrust` approval warning, as before)
- Submission 7 (3 Dec 2026): package **Validated**, all four listings
  **Updated** with the 3.7.8 texts, certification passed and 3.7.8 published
  the same day
- Public Store data (3 Dec 2026): catalog package
  `NHoartApps.ToolboxforWindows_3.7.8.0_x64__3k56c0689t70p`; Store page
  `developerName` **NHoartApps**, `publisherCopyrightInformation`
  **© 2026 NHoartApps**; `publisherName` still **NhoartApps**
- Partner Center account (3 Dec 2026): one product, Windows publisher ID and
  publisher display name `NhoartApps`; the publisher-name availability check
  rejects the case-only `NHoartApps` as not available

## One-time setup

### 1. Reserve the developer account and name

1. Create an **individual account** at <https://storedeveloper.microsoft.com>.
   It is free but requires identity verification with an ID and a selfie.
2. Reserve the product name in Partner Center under **Apps and games → New
   product** – **Toolbox for Windows** is reserved for this product. If a name is
   taken, pick a unique one; the display name in the package stays
   “Toolbox for Windows”.
3. Copy these values under **Package/Identity**:
   - `Package/Identity/Name` → `identityName`
   - `Package/Identity/Publisher` → `publisher`

### 2. Enter the Store identity

`windows/store/store.config.json` is already filled in for this product:

```json
{
  "identityName": "NHoartApps.ToolboxforWindows",
  "publisher": "CN=4C6F0CE5-5A19-4199-945D-0218158D3762",
  "publisherDisplayName": "NHoartApps",
  "applicationId": "Toolbox",
  "displayName": "Toolbox for Windows",
  "storeId": "9P4FPTHZHVJD"
}
```

`identityName` and `publisher` must match the Partner Center values; the Store
compares the identity name case-insensitively (the manifest uses
`NHoartApps.ToolboxforWindows` while Partner Center displays
`NhoartApps.ToolboxforWindows`, and the package validates). The `publisher` CN
must match exactly. The Store re-signs the package later; a certificate of your
own is not needed.

The values are already set for this product:

| Field | Value |
| --- | --- |
| `identityName` | `NHoartApps.ToolboxforWindows` |
| `publisher` | `CN=4C6F0CE5-5A19-4199-945D-0218158D3762` |
| `publisherDisplayName` | `NHoartApps` |
| `displayName` | `Toolbox for Windows` |
| Store ID | `9P4FPTHZHVJD` |

### 3. Build the AppX

The **Microsoft Store (AppX)** workflow builds the package on `windows-latest`.
It runs on every `v*` tag push and manually via **Actions → Microsoft Store
(AppX) → Run workflow**. The Store build pins `toolsets.winCodeSign` to `1.1.0`
(Windows Kits 10.0.26100.0); the old `winCodeSign-2.6.0` toolchain is no longer
reliable for AppX on current Windows runners. It also removes the GitHub
`publish` configuration from the NSIS build; publishing happens exclusively
through the workflow. On failure the workflow writes the last lines of the build
log into the job summary.

- The Store build **always** writes `en-US`, `de-DE`, `es-ES` and `fr-FR` into
  the AppX manifest, with `en-US` first: the first entry is the package's
  default language and the fallback Windows uses when none of the user's
  languages is supported. The central list lives in
  `windows/scripts/appx-languages.js`; `windows/package.json` and the build must
  contain exactly these four languages, otherwise the build aborts.
- After the build, `windows/scripts/verify-appx.ps1` checks the finished
  package: identity, package version, `x64`, **exactly** the four languages and
  `en-US` as the first (default) entry. Any deviation fails the workflow before
  an artifact is uploaded.
- The run stores the artifact **Toolbox-appx**, containing
  `Toolbox-<version>.appx` and `SHA256SUMS.txt`.
- Before the real identity is entered, **Test build with placeholder identity**
  can verify the packaging. That package **cannot** be submitted to the Store and
  is called **Toolbox-appx-test**.
- Check locally: `cd windows && npm run dist:store -- --check` (also shows the
  four languages).
- Build locally: `npm run dist:store` (requires Windows or Parallels), then run
  `powershell -NoProfile -ExecutionPolicy Bypass -File scripts\verify-appx.ps1`.

The existing `windows-exe.yml` workflow is unchanged. The Store version is
**not** published as a GitHub release asset.

### 4. Upload the AppX to Partner Center

Current state (3 Dec 2026): Submission 7 (`1152921505702585880`) with
`Toolbox-3.7.8.appx` (version `3.7.8.0`, checksum above) passed certification
and published 3.7.8. The steps below describe the flow of a submission and
apply unchanged to later versions.

1. **Start the workflow:** **Actions → Microsoft Store (AppX) → Run workflow**.
   For a release a `v<version>` tag is enough; the workflow then runs
   automatically. Wait until the run is green and the **Verify AppX manifest**
   step has confirmed the four languages.
2. **Download the artifact:** Open the run and download **Toolbox-appx** under
   **Artifacts**. Unpack it. Do **not** use the `Toolbox-appx-test` artifact from
   a test build.
3. **Verify the file:** On Windows, compare the checksum:

   ```powershell
   Get-FileHash (Get-ChildItem .\Toolbox-*.appx).FullName -Algorithm SHA256
   Get-Content .\SHA256SUMS.txt
   ```

   Only the downloaded AppX should be in the folder. Both SHA256 values must
   match. On macOS, `node scripts/verify-release.js v<version>` in the
   repository root downloads the release artifacts and checks the AppX checksum
   and manifest as well. Optionally verify the manifest again (in the repository
   under `windows`):

   ```powershell
   powershell -NoProfile -ExecutionPolicy Bypass -File scripts\verify-appx.ps1 -Path (Get-ChildItem .\Toolbox-*.appx).FullName
   ```

4. **Open Partner Center:** **Apps and games → Toolbox for Windows →
   Submission → Packages**.
5. **Replace the old package:** If a package of an earlier version is still in
   the submission, remove it through the package actions and wait until it is no
   longer listed.
6. **Upload the new package:** Choose **Upload package** and select
   `Toolbox-<version>.appx`. Do **not** upload a certificate; the Store signs
   the package on submission. Wait until the status reads **Validated**.
7. **Check the languages:** Under **Languages supported in packages**,
   **German, English, Spanish and French** must be listed. If one is missing, do
   not submit: check the artifact and the workflow log and start the build
   again.
8. **Save the submission:** The remaining details stay unchanged. Only continue
   with section 5 once the package is validated and the four languages are shown.

### 5. Review and submit the remaining submission details

The first submission cannot be created through the API and must be done
manually:

1. **Properties**: category **Productivity**, system requirement
   **Windows 10 (1809) or newer, 64-bit**.
2. **Age rating**: no content harmful to minors (3+).
3. **Pricing**: free.
4. **Store listing**: values from [Submission: texts and details](#submission-texts-and-details).
5. **Privacy policy**: <https://github.com/NHoart/Toolbox/blob/main/PRIVACY.md>
6. **Support**: <https://github.com/NHoart/Toolbox/issues>
7. **Submit for certification** and wait for the certification.

After publication, store the Store URL
`https://apps.microsoft.com/detail/<StoreId>` as the repository variable
**`STORE_URL`** (Settings → Secrets and variables → Actions → Variables). The
release notes of new releases then automatically add a Store row to the
installation table. Without `STORE_URL` the row stays empty.

### 6. Later updates

1. Bump `version` in `windows/package.json` and push a `v<version>` tag.
2. The Store workflow builds the new `.appx` and checks the four languages.
3. Download the artifact, compare the checksum and upload the `.appx` to Partner
   Center as a new submission (steps from section 4).
4. The Store updates installed apps; `electron-updater` is disabled in the Store
   version.

Submission 7 used `Toolbox-3.7.8.appx` from run `47130887161` (3 Dec 2026) and
published 3.7.8 on 3 Dec 2026. Submission 6 published 3.7.7 on 3 Dec 2026; it
superseded 3.7.6 and 3.7.5. Submission 5 used `Toolbox-3.7.5.appx` from run `46139026803`
(28 Nov 2026) and published 3.7.5 on 29 Nov 2026. It supersedes
`Toolbox-3.7.4.appx` (run `46014096867`, never submitted) and
`Toolbox-3.7.3.appx` (run `44847964079`, Submission 4, superseded). The
existing `v3.7.1` artifact was built before the Settings change and must not be
reused; `Toolbox-3.7.2.appx` predates the brand header.

Later automation can use the Microsoft Store Developer CLI with an Entra ID app.
That requires seller ID, tenant ID, client ID and client secret; these
credentials do not belong in the repository.

## Sync and data

- The package declares `runFullTrust` and `privateNetworkClientServer`.
  Bonjour/mDNS and TCP work as in the EXE version.
- On first launch of the Store version, an existing
  `%APPDATA%\Toolbox\data.json` is copied into the packaged AppData area if no
  file exists there yet. The EXE installation stays untouched. Close the EXE
  beforehand so the most recent state is taken over.
- Test on a real Windows PC: start the Store app, allow access for **Private
  networks**, enter the same sync name as on Mac/iPhone and sync with all three
  variants.
- The Store version needs no internet connection for syncing. The Windows network
  profile must be “Private”.

## Submission: texts and details

All values for a Store submission, in the order of Partner Center. The AppX
declares `de-DE`, `en-US`, `es-ES` and `fr-FR`; the app interface follows the
Windows language and falls back to **English** for other languages. In Settings
the language can additionally be set manually to German, English, Spanish or
French; **System language** keeps following Windows. The Store listings also
exist in English (United States), Spanish (Spain) and French (France). Product
ID: `9P4FPTHZHVJD`.

> **Historical note:** `Toolbox-3.6.0.appx` carried the four languages and the
> manual language choice and was published in the Store on 18 Nov 2026; it is
> superseded. 3.7.8 is live and declares the same four languages. 3.3.2 was
> removed from that earlier submission. The build runs on Windows or through the
> **Microsoft Store (AppX)** workflow; it is not possible on macOS.

### Store listing (de-DE)

The German listing stays in German on purpose; it is the localized Store entry.

**Product name:** `Toolbox for Windows` (reserved) · **Display name in the
package:** `Toolbox for Windows`. Listing and package names are therefore
identical.

**Short description (under 270 characters):**

> Wassertracker, Zähler, Einheitenrechner und Alltagswerkzeuge – mit Abgleich
> im lokalen WLAN zwischen Windows, Mac und iPhone.

**Description:**

> Toolbox bündelt sechs Alltagswerkzeuge in einer App – ohne Konto, ohne Cloud
> und ohne Server.
>
> • Wassertracker: Tagesziel, Fortschrittsring, Schnellwahl für Glas und
> Flasche sowie Verlauf der letzten 30 Tage
> • Zähler: Plus/Minus, Undo, Reset, Auto-Zählmodus und benannte, gespeicherte
> Zählerstände
> • Einheiten: Umrechnung zwischen MB/GB und Mbit/MB
> • Downloadzeit: geschätzte Dauer aus Dateigröße und Geschwindigkeit
> • Stromverbrauch: Energie aus Leistung und Nutzungsdauer, optional mit
> Kosten zum eigenen kWh-Preis
> • Lokaler Abgleich: Windows, Mac und iPhone tauschen Wasser- und
> Zählerstände direkt im WLAN aus
>
> Alle Daten bleiben auf den Geräten. Es gibt kein Benutzerkonto, keine
> Anmeldung, keine Telemetrie und keine Werbung. Der Abgleich läuft nur im
> lokalen Netzwerk und ist nicht zusätzlich verschlüsselt; dafür auf allen
> Geräten denselben Sync-Namen eintragen.
>
> Die Windows-Fassung läuft unter Windows 10 (Version 1809) oder neuer, 64 Bit.
> Updates kommen über den Microsoft Store.

**Product features (max. 20, 200 characters each):**

1. Wassertracker mit Tagesziel, Fortschrittsring und Verlauf der letzten 30 Tage
2. Schnellwahl für Glas und Flasche sowie frei wählbare Menge von 1 bis 10.000 ml
3. Zähler mit Plus/Minus, Undo, Reset, Auto-Zählmodus und gespeicherten Zählerständen
4. Einheitenrechner für MB/GB und Mbit/MB
5. Downloadzeit-Rechner aus Dateigröße und Geschwindigkeit
6. Stromverbrauchsrechner mit optionaler Kostenberechnung zum eigenen kWh-Preis
7. Abgleich im lokalen WLAN zwischen Windows, Mac und iPhone – ohne Konto und ohne Cloud
8. Alle Daten bleiben lokal: keine Telemetrie, keine Werbung

**Keywords (max. 7, 40 characters each, 21 words total):**

`Wassertracker` · `Wasser trinken` · `Zähler` · `Einheitenrechner` ·
`Downloadzeit berechnen` · `Stromverbrauch berechnen` · `WLAN Sync`

**Copyright:** © 2026 NHoartApps

**Developed by:** NHoartApps

**Support:** <https://github.com/NHoart/Toolbox/issues>  
**Website:** <https://github.com/NHoart/Toolbox>  
**Privacy policy:** <https://github.com/NHoart/Toolbox/blob/main/PRIVACY.md>  
**Additional license terms:** Proprietary – all rights reserved. The source code
is publicly readable; use and redistribution are governed by the LICENSE in the
repository: <https://github.com/NHoart/Toolbox/blob/main/LICENSE>  
**Store logo:** `windows/store/StoreListingIcon.png` (300 × 300, 1:1)  
**Screenshots:** six PNGs each (2464 × 1648) uploaded per language in the Store
listing. The files live under `windows/store/screenshots/<language>/`
(`de`, `en`, `es`, `fr`); motifs in tab order: today (water tracker), history,
units, counter, download time and power usage.  
**What's new in this version:** the live Store lists **3.7.8**
(`Toolbox-3.7.8.appx`, Submission 7).

**3.7.8 texts (published in Submission 7):** 3.7.8 corrects
the developer and copyright details to NHoartApps; there are no functional
changes.

- de-DE: `Entwickler- und Copyright-Angaben korrigiert: Toolbox wird jetzt als NHoartApps ausgewiesen. Keine funktionalen Änderungen.`
- en-US: `Corrected the developer and copyright details: Toolbox is now credited as NHoartApps. No functional changes.`
- es-ES: `Se han corregido los datos del desarrollador y del copyright: Toolbox figura ahora como NHoartApps. Sin cambios funcionales.`
- fr-FR: `Correction des informations sur le développeur et le copyright : Toolbox est désormais crédité sous NHoartApps. Aucun changement fonctionnel.`

**3.7.7 texts (published in Submission 6; superseded by 3.7.8):** 3.7.7
supersedes the built 3.7.6 AppX and adds the French zero-day label to the water
statistics fix. These were the texts in the published listing:

- de-DE: `Tage ohne Eintrag zählen nicht mehr in der Wasserstatistik: Der Durchschnitt, die erreichten Tagesziele und die Tagesliste beziehen sich nur noch auf Tage, an denen tatsächlich Wasser eingetragen wurde. Ein ausgelassener Tag senkt den Durchschnitt daher nicht mehr und gilt nicht als verpasstes Ziel; das Diagramm zeigt weiterhin die letzten 30 Tage. Ohne Einträge erscheint in der Liste „Noch keine Einträge.“ statt 30 Zeilen mit 0 ml.`
- en-US: `Days without an entry no longer count in the water statistics: the average, the number of goals reached and the day list are based only on days on which water was actually logged. A skipped day therefore no longer lowers the average or counts as a missed goal; the chart still spans the last 30 days. When nothing was logged, the list now says “No entries yet.” instead of 30 rows with 0 ml.`
- es-ES: `Los días sin registro ya no cuentan en las estadísticas de agua: la media, los objetivos alcanzados y la lista de días se basan solo en los días en los que se registró agua. Por eso, un día omitido ya no reduce la media ni cuenta como un objetivo incumplido; el gráfico sigue mostrando los últimos 30 días. Si no hay registros, la lista muestra «Aún no hay registros» en lugar de 30 filas con 0 ml.`
- fr-FR: `Les jours sans saisie ne comptent plus dans les statistiques d’eau : moyenne, objectifs atteints et liste des jours ne portent que sur les jours réellement saisis. Un jour ignoré ne fait donc plus baisser la moyenne et ne compte plus comme un objectif manqué ; le graphique couvre toujours les 30 derniers jours. Sans saisie, la liste affiche « Aucune saisie pour le moment » et le libellé « 0 sur 0 jour » au lieu de 30 lignes à 0 ml.`

**3.7.6 texts (built but never submitted; superseded by 3.7.7):** the de-DE,
en-US and es-ES texts are identical to the 3.7.7 block; only the French text
changed. `Toolbox-3.7.6.appx` was built from the `v3.7.6` tag (run
`47000294108`, checksum and manifest verified) but is not submitted.

**3.7.5 texts (historical, Submission 5; superseded by 3.7.6):** built from the `v3.7.5` tag
by run `46139026803` on 28 Nov 2026. These texts cover the counter-sync fix,
the immediate widget/Siri sync and the auto-count behavior:

- de-DE: `Der Zähler wird beim Abgleich nicht mehr unerwartet zurückgesetzt: Zählerstand und automatische Zählgeschwindigkeit haben jetzt getrennte Änderungszeiten, sodass eine reine Geschwindigkeitsänderung keinen neueren Zählerstand eines anderen Geräts mehr überschreibt. Wasser, das über das Widget oder Siri eingetragen wird, erreicht die anderen Geräte jetzt sofort, solange die App läuft. Ein laufendes automatisches Zählen läuft außerdem mit der neuen Geschwindigkeit weiter; erst ein neuerer Zählerstand eines anderen Geräts stoppt es.`
- en-US: `The counter no longer resets unexpectedly during sync: its value and the automatic counting speed now have separate change times, so a speed-only change no longer overwrites a newer value from another device. Water logged from the widget or via Siri now reaches the other devices immediately while the app is running. A running automatic count also keeps going at the new speed; only a newer counter value from another device stops it.`
- es-ES: `El contador ya no se reinicia de forma inesperada al sincronizar: su valor y la velocidad de conteo automático ahora tienen marcas de tiempo separadas, por lo que un cambio solo de velocidad ya no sobrescribe un valor más reciente de otro dispositivo. El agua registrada desde el widget o mediante Siri ahora llega de inmediato a los demás dispositivos mientras la app está abierta. Además, el conteo automático en curso sigue funcionando con la nueva velocidad; solo un valor más reciente de otro dispositivo lo detiene.`
- fr-FR: `Le compteur n’est plus réinitialisé de façon inattendue lors de la synchronisation : sa valeur et la vitesse de comptage automatique ont désormais des horodatages séparés, si bien qu’un simple changement de vitesse n’écrase plus une valeur plus récente d’un autre appareil. L’eau enregistrée depuis le widget ou via Siri arrive maintenant immédiatement sur les autres appareils tant que l’application est ouverte. De plus, un comptage automatique en cours continue à la nouvelle vitesse ; seule une valeur plus récente venant d’un autre appareil l’arrête.`

**3.7.4 texts (historical, never submitted; superseded by 3.7.5):** 3.7.4 fixes
the water-tracker sync and keeps Undo limited to the current day:

- de-DE: `Keine unerwarteten Wassermengen mehr beim Abgleich: Eine Änderung der Glas- oder Flaschengröße bzw. des Tagesziels überschreibt keinen neueren Wasserstand eines anderen Geräts mehr. „Rückgängig“ bezieht sich außerdem nur noch auf den aktuellen Tag.`
- en-US: `No more unexpected water amounts when syncing: changing the glass or bottle size or the daily goal no longer overwrites a newer water level from another device. Undo now applies only to the current day.`
- es-ES: `Se acabaron las cantidades de agua inesperadas al sincronizar: cambiar el tamaño del vaso o de la botella o el objetivo diario ya no sobrescribe un nivel de agua más reciente de otro dispositivo. «Deshacer» ahora solo afecta al día actual.`
- fr-FR: `Fin des quantités d’eau inattendues lors de la synchronisation : modifier la taille du verre ou de la bouteille, ou l’objectif quotidien, n’écrase plus un niveau d’eau plus récent d’un autre appareil. « Annuler » ne concerne désormais que le jour actuel.`

**3.7.3 texts (historical, Submission 4):** these texts added the brand header
and kept the Store Settings without an Updates section:

- de-DE: `Die Titelzeile zeigt jetzt das Toolbox-App-Logo mit App-Namen und Untertitel. Die Einstellungen der Store-Fassung enthalten weiterhin keinen Update-Bereich; Updates kommen automatisch über den Microsoft Store.`
- en-US: `The title bar now shows the Toolbox app logo with the app name and subtitle. The Store version's Settings still have no Updates section; updates are delivered automatically by the Microsoft Store.`
- es-ES: `La barra de título ahora muestra el logotipo de Toolbox con el nombre y el subtítulo de la app. Los Ajustes de la versión de Store siguen sin una sección de actualizaciones; Microsoft Store entrega las actualizaciones automáticamente.`
- fr-FR: `La barre de titre affiche désormais le logo de Toolbox avec le nom et le sous-titre de l'application. Les paramètres de la version Store n'ont toujours pas de section Mises à jour ; le Microsoft Store fournit les mises à jour automatiquement.`

### Additional Store listings (en-US, es-ES, fr-FR)

The **English (United States)**, **Spanish (Spain)** and **French (France)**
listings are complete and each has six language-specific screenshots.
Descriptions, short descriptions, eight features each, seven keywords each as
well as copyright, license and developer details are translated. The earlier
notes about a German-only interface were removed once the app was localized to
de/en/es/fr.

The screenshots show the interface in the respective Store language. The images
were produced with the localized app; the German listing still uses the German
screenshots.

The 3.7.7 set was re-rendered on 3 December 2026 after the French history label
changed to the singular at zero; only `fr/fr-02-history.png` changed, the other
23 images were reproduced byte for byte. The capture disables animations, so
repeated runs produce identical images.

`capture-store-screenshots.js` writes `manifest.json` next to the images with a
SHA-256 of the Windows interface (`windows/renderer`, `windows/preload.js`,
`windows/src/store.js`, `windows/src/protocol.js`) and of every image. The
checker compares both, so a re-rendered set no longer looks stale just because
an image is byte-identical to an older commit. The manifest contains only
content hashes, so a repeat capture with unchanged files is byte-identical. The
French zero-day wording is fixed; the empty state now reads “0 sur 0 jour”.

The set from 19 November 2026 was rejected in certification on 20 November 2026
(policy **10.1.1.3, Inaccurate Representation**): it had been captured from the
Mac app and showed macOS window controls. The screenshots are now rendered by
the Windows renderer with the app's own header and logo, without any foreign
window chrome, at 2464 × 1648. Regenerate them from `windows` with:

```bash
node_modules/.bin/electron scripts/capture-store-screenshots.js
```

Before uploading, `node scripts/check-store-screenshots.js` reports missing or
outdated images and verifies the capture manifest; `--live` also compares the
four Store listings with the catalog (count and size; the Store re-encodes
uploads).

The script renders the six tabs in German, English, Spanish and French and
writes them to `windows/store/screenshots/<language>/`. Upload the new set for
all four languages; the live listing keeps the older set until the corrected
submission passes certification.

The **package languages** in `windows/package.json` are `en-US`, `de-DE`,
`es-ES` and `fr-FR`. The 3.7.8 AppX `Toolbox-3.7.8.appx` declares the same four
languages in its `AppxManifest.xml`, with `en-US` listed first, and it keeps the
manual language choice.

### Pricing and availability

| Field | Value |
| --- | --- |
| Price | Free |
| Free trial | No |
| In-app purchases | No |
| Markets | All markets where the Microsoft Store is available |
| Device family | Windows 10/11 (Desktop), x64 |
| Publication | Immediately after certification – published on 17 Nov 2026 |
| Sale prices/offers | None |

### Properties

**Category:** Productivity (no subcategory)

**System requirements:**

| Field | Value |
| --- | --- |
| Operating system | Windows 10, version 1809 (build 17763) or newer |
| Architecture | x64 |
| Memory | 4 GB (recommended) |
| DirectX | Not required |
| Graphics | Not required |
| Free disk space | about 400 MB (recommended) |

**Additional system requirements (max. 11, 200 characters each):**

- For syncing over the local Wi-Fi network: the same network with the “Private”
  profile, permission for private networks in the Windows firewall and the same
  sync name on all devices.
- An internet connection is only needed for updates from the Microsoft Store;
  all tools and the sync work offline.

**Capability justifications (if requested in Partner Center):**

- `runFullTrust`: Toolbox is an Electron desktop app that runs as a fully
  trusted Win32 application outside the UWP sandbox. The capability is required
  to run the interface, the local storage under `%APPDATA%\Toolbox` and the
  device sync.
- `privateNetworkClientServer`: The optional sync uses Bonjour/mDNS and TCP on
  the local network to exchange water and counter values between Windows, Mac
  and iPhone. No data is transmitted to the internet; without a sync name the
  sync is inactive.

**Age rating (IARC):** questionnaire answered completely with “No” and saved.
Result: USK 0 (“Approved without age restriction”), PEGI 3, ESRB Everyone,
IARC 3+, Microsoft Store 3+. The IARC terms of use were accepted.

### Submission options

- **Device family:** Windows 10/11, x64 (no Xbox version)
- **Discoverability:** show in search results and when browsing the Store, not
  only via direct link
- **Publication:** immediately after successful certification
- **Justification for `runFullTrust` (max. 500 characters):**

> Toolbox is an Electron-based MSIX desktop app. runFullTrust is required to
> launch the packaged desktop executable and its bundled Chromium/Node.js
> runtime; without it the app cannot start. The app stores data locally and
> uses privateNetworkClientServer only for optional LAN sync between the
> user's own devices. It installs no services, drivers, or background
> components, requires no admin rights, and does not bypass Store policies.

- **Notes for certification:**

> Toolbox is an Electron desktop app (Win32, x64) without sign-in and without a
> cloud. The Store build has no Updates section in Settings; the Microsoft Store
> delivers all updates and the app does not check GitHub. On first launch
> Windows may ask for the firewall permission for private networks; it is only
> needed for the optional device sync via Bonjour/mDNS and TCP and can be
> declined without restricting the other features. The sync is inactive without
> a sync name. One device is enough to review the app; syncing requires two
> devices on the same Wi-Fi network with an identical sync name. No data is sent
> to third parties and no telemetry is collected.

### Before submitting

- [x] Upload the original five screenshots per language
- [x] Answer the IARC questionnaire completely and save the age ratings
- [x] Fill in pricing and availability, properties, Store listing and submission options
- [x] Upload and validate AppX 3.3.2 (`Toolbox-3.3.2.appx`)
- [x] Remove 3.3.2 from the submission; 3.4.0 remains the only package
- [x] Complete the additional en-US and es-ES Store listings
- [x] Build the app localization de/en/es/fr into the renderer
- [x] Complete the additional fr-FR Store listing
- [x] Store build declares and verifies `de-DE`, `en-US`, `es-ES`, `fr-FR`
- [x] Replace the screenshots per language with captures of the localized UI
- [x] Build the new AppX 3.4.0 with de/en/es/fr
- [x] Upload and validate `Toolbox-3.4.0.appx` in Partner Center
- [x] Submit on 16 Nov 2026, certified and published on 17 Nov 2026
- [x] Build, validate and publish `Toolbox-3.6.0.appx` on 18 Nov 2026
- [x] Set `STORE_URL` as a repository variable
      (`https://apps.microsoft.com/detail/9P4FPTHZHVJD`)
- [x] Replace the Store screenshots in Partner Center with the six-tab set
      (Submission 3, 19 Nov 2026, all four languages)
- [x] Build `Toolbox-3.7.2.appx` from commit `dca01d1` with the Settings
      change (run `44573892233`, checksum verified)
- [x] Cancel Submission 3 and re-submit it with `Toolbox-3.7.2.appx`
      (19 Nov 2026)
- [x] Enter the "What's new" texts above in the four Store listings
- [x] Update the certification notes with the removed Updates section
- [x] Submit Submission 3 for certification (rejected 20 Nov 2026, 10.1.1.3)
- [x] Re-render the six screenshots per language from the Windows interface
      (21 Nov 2026, `scripts/capture-store-screenshots.js`)
- [x] Upload the Windows-rendered screenshots for all four languages and
      resubmit (21 Nov 2026, Submission 3 with `Toolbox-3.7.2.appx`)
- [x] Publish Submission 3 (`Toolbox-3.7.2.appx`) on 21 Nov 2026
- [x] Build `Toolbox-3.7.3.appx` from commit `ab5c0f5` with the brand header
      (run `44847964079`, checksum verified)
- [x] Replace the package and submit Submission 4 with `Toolbox-3.7.3.appx`
      (21 Nov 2026, later published as 3.7.3)
- [x] Update the 3.7.3 "What's new" texts in all four Store listings
- [x] Build `Toolbox-3.7.4.appx` from the `v3.7.4` tag (run `46014096867`, checksum verified)
- [x] Prepare the 3.7.4 "What's new" texts in all four languages (superseded by 3.7.5)
- [x] Build `Toolbox-3.7.5.appx` from the `v3.7.5` tag (run `46139026803`, checksum verified)
- [x] Prepare the 3.7.5 "What's new" texts in all four languages
- [x] Confirm Submission 4 (3.7.3) passed certification and published
- [x] Upload `Toolbox-3.7.5.appx`, enter the 3.7.5 "What's new" texts in all four
      listings and submit Submission 5 (29 Nov 2026, `1152921505702542254`)
- [x] Submission 5 passed certification and 3.7.5 published (29 Nov 2026)
- [x] Updated the live version here and in `README.md`
- [x] Prepare the 3.7.6 "What's new" texts in all four languages
- [x] Build `Toolbox-3.7.6.appx` from the `v3.7.6` tag (run `47000294108`,
      checksum verified)
- [x] Re-render the Store screenshots for 3.7.6 (only the history motif changed)
- [x] 3.7.6 was built but not submitted; 3.7.7 supersedes it
- [x] Prepare the 3.7.7 "What's new" texts in all four languages
- [x] Build `Toolbox-3.7.7.appx` from the `v3.7.7` tag (run `47114149334`,
      checksum verified)
- [x] Re-render the Store screenshots for 3.7.7 and record them in the capture
      manifest (only the French history motif changed)
- [x] Upload `Toolbox-3.7.7.appx`, paste the 3.7.7 "What's new" texts and the
      re-rendered screenshots into the four Store listings and submit
      Submission 6 (3 Dec 2026, `1152921505702585213`)
- [x] Submission 6 passed certification and 3.7.7 published
- [x] Prepare the 3.7.8 "What's new" texts in all four languages
- [x] Build `Toolbox-3.7.8.appx` from the `v3.7.8` tag (run `47130887161`,
      checksum verified)
- [x] Correct the developer and copyright details to NHoartApps in the package
      metadata, all four listings and the repository
- [x] Upload `Toolbox-3.7.8.appx`, paste the 3.7.8 "What's new" texts into the
      four Store listings and submit Submission 7 (3 Dec 2026,
      `1152921505702585880`)
- [x] Submission 7 passed certification and 3.7.8 published; the catalog
      serves `3.7.8.0`
