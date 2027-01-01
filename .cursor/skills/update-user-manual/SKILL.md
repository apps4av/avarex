---
name: update-user-manual
description: >-
  Updates USER_MANUAL.md to match current code, keeps a Quick Start at the
  front, adds an AvareX Releases changelog entry at the back whenever
  pubspec.yaml version changes, keeps only the last 5 releases, and syncs
  store/whatsnew from that entry.
  Use when bumping version, editing pubspec.yaml, writing release notes,
  updating USER_MANUAL.md, or documenting user-facing AvareX changes.
  Run tests and regenerate manual screenshots only when the user asks to
  increment the version. Do not run those after ordinary code or UI changes.
---

# Update User Manual

Keep `USER_MANUAL.md` accurate against the code. Put a **Quick Start** at the front of the document. Put **AvareX Releases** at the back. Add a release note at the top of **AvareX Releases** for every new `version:` in `pubspec.yaml`, keep only the last 5 release entries, and sync store “What’s new” from that same entry.

Do this in the same turn as a version bump. Do not wait to be asked.

Run tests and regenerate `assets/docs/screenshots/` only when the user asks to increment the version. After an ordinary code, UI, or manual-text change, do not run `flutter test`, integration tests, or the screenshot capture tests, and do not copy new images into `assets/docs/screenshots/`.

## File Locations

- **Source**: `USER_MANUAL.md` (root directory)
- **Website PDF**: `docs/USER_MANUAL.pdf` (written by the regenerate script)
- **Play / TestFlight notes**: `store/whatsnew/whatsnew-en-US`

After a version bump, recapture screenshots, then regenerate the PDF. The regenerate script writes only `docs/USER_MANUAL.pdf`. Do not write `docs/USER_MANUAL-X.Y.Z.pdf`. Help downloads `USER_MANUAL.pdf`. The app bundles `USER_MANUAL.md`, not the PDF. After an ordinary manual-text change, leave existing screenshots and `docs/USER_MANUAL.pdf` in place.

## Workflow

```
- [ ] Read version from pubspec.yaml (the X.Y.Z before +build)
- [ ] Read the top changelog version in USER_MANUAL.md (first **X.Y.Z** after ## AvareX Releases)
- [ ] Find the last pubspec version change in git (see below)
- [ ] Diff user-facing code since that commit
- [ ] Keep Quick Start at the front and AvareX Releases at the back
- [ ] Update Quick Start and manual body sections that no longer match the app
- [ ] If version is new, insert a changelog block at the top of AvareX Releases
- [ ] If version already has an entry, update that entry's bullets
- [ ] Keep only the last 5 release entries; drop older ones
- [ ] Sync store/whatsnew/whatsnew-en-US from the latest AvareX Releases entry
- [ ] If the user asked to increment the version: run tests, regenerate manual screenshots, then regenerate the PDF
```

## Document order

`USER_MANUAL.md` uses this order. Keep it on every update.

1. Title and short intro
2. **Quick Start** (immediately after the intro, before section 1)
3. Numbered body sections 1–17
4. **AvareX Releases** (last section of the document; newest version first; last 5 releases only)

If **AvareX Releases** is not the last `##` section, move the whole section to the end. If **Quick Start** is missing or is not immediately after the intro, put it there. Do not leave release notes at the front.

## Quick Start

Keep **Quick Start** short. It is a first-flight intro, not a copy of the full manual. Use numbered steps and the app's own labels. Put a screenshot with each step, using files in `assets/docs/screenshots/`.

It must include these workflows, in this order:

1. Set `→D` to an airport by long-pressing it on `MAP`, then tapping `→D` on the destination popup.
2. Turn layers on or off from `MAP` → `Layers` (opacity `0` is off; above `0` is on).
3. Change the chart type from `MAP` → `Chart Type`.
4. Find an airport from the `FIND` tab (`Search`, then the airport row).
5. Check plates of that airport (`Plates` on the destination popup, or the `PLATE` tab).
6. Check CSUP of that airport (`CSUP` on the destination popup, or the `CSUP` tab).

Tell the pilot to make sure **Plates** and **CSUP** for their area are downloaded before opening them. Point to `MAP` → `Menu` → `Download` if those files are missing.

When those controls, labels, or paths change, update Quick Start text in the same turn as the rest of the manual. Recapture Quick Start screenshots only when the user asks to increment the version.

## Changes since last pubspec version

Changelog bullets and manual edits come from git history, not from memory or this chat.

1. Read current `version:` from `pubspec.yaml`. Changelog heading is the part before `+` (e.g. `0.0.120` from `0.0.120+120`). Never use the `+` build number, `msix_version`, or snap version.
2. Read HEAD's version:

```bash
git show HEAD:pubspec.yaml | sed -n 's/^version: //p'
```

3. Find the commit that last **changed** the pubspec version (newest first):

```bash
git log --format='%H' -G '^version:' -- pubspec.yaml
```

4. Choose the range start (`SINCE`):

| Working tree vs HEAD | `SINCE` |
|----------------------|---------|
| version **differs** from HEAD (bump not committed yet) | First hash from that log (last committed version change) |
| version **matches** HEAD (bump already committed) | **Second** hash from that log (the previous version change) |

5. Collect this release's changes (include uncommitted work):

```bash
git log --oneline ${SINCE}..HEAD
git diff ${SINCE} -- lib/
```

6. Write changelog and manual only from user-facing app changes in that range (screens, drawers, tabs, map layers, plan/plate/find). Skip CI, store upload, secrets, and pubspec-only edits.

If git history is missing or `SINCE` cannot be found, say so and stop rather than inventing bullets.

## Versions

Source of truth is the current `version:` in `pubspec.yaml`. Changelog headings use **version name only** (e.g. `0.0.120`), never `+120`, `msix_version`, or `snap/snapcraft.yaml`.

Find the current top entry: first `**X.Y.Z**` after `## AvareX Releases`.

| Situation | Action |
|-----------|--------|
| version is new (not the top Releases entry) | Insert a new changelog block immediately under `AvareX Releases`, then drop entries older than the last 5 |
| version already is the top entry | Update that entry's bullets; do not add a second block |
| Version was not bumped | Still fix Quick Start and the manual body if code/UI changed; do not invent a version |

After any changelog insert or update, **AvareX Releases** must contain at most 5 version blocks. Drop the oldest entries until 5 remain.

If this session is bumping the version, add/update the changelog even if the user did not mention the manual. Also run tests and regenerate manual screenshots in that same version-bump turn.

## Tests and screenshots

Do this only when the user asks to increment the version. Skip it after ordinary feature, bug-fix, or manual-text work unless the user separately asks to run tests or refresh screenshots.

1. Run the unit and widget tests:

```bash
flutter test
```

2. Recapture user-manual screenshots on macOS:

```bash
flutter test integration_test/screenshot_test.dart -d macos
```

The capture writes PNGs under the app documents directory `avarex_screenshots`. Copy them into `assets/docs/screenshots/`.

3. After the new screenshots are in place, regenerate the PDF with the command in Step 5.

## Changelog format

Insert **immediately after** `## AvareX Releases`. Copy this shape exactly (blank line after the heading and after the version, period at end of each bullet):

```markdown
## AvareX Releases

**0.0.121**

- Fixed Plan waypoint reorder.
- Bug fixes.

**0.0.120**
```

Bullet rules:

- Short, user-facing. What a pilot sees, not class names or file paths.
- One idea per `- ` line. Start with a verb or concise phrase (`Fixed`, `Added`, `Enable`, `Change`).
- End with a period.
- Use the app's own labels (`MAP`, `PLAN`, `Cloud`, `Brief`).
- Use `Bug fixes.` only for leftover non-user-visible fixes after the real bullets.
- Do not add dates, authors, issue numbers, or build (`+N`) numbers.
- Do not rewrite the remaining older entries.
- Keep only the last 5 release entries. Drop older version blocks.

## Play / TestFlight what’s new

After the latest **AvareX Releases** bullets are written or updated, regenerate store notes:

```bash
bash .github/scripts/update-whatsnew.sh
```

That script copies the latest changelog bullets into `store/whatsnew/whatsnew-en-US` (Play’s 500-character limit). CI also runs it before a store upload. Do not hand-edit `whatsnew-en-US`; change the manual changelog and run the script.

## When to Apply (manual body)

After completing code changes that affect:
- New features or screens
- UI controls, buttons, or navigation paths
- Menu entries or drawer items
- Platform-specific availability
- Map layers, chart types, or overlays
- Step-by-step user workflows
- Any Quick Start path (Direct-To, layers, chart type, FIND, plates, CSUP)

## Manual Structure Reference

The `USER_MANUAL.md` follows this organization:

| Section | Content |
|---------|---|
| Quick Start | First-flight intro with screenshots: Direct-To by long-press, layers, chart type, FIND, plates, CSUP; download Plates and CSUP for the area |
| 1 | Before You Start (safety, requirements, onboarding) |
| 2 | Platform Feature Availability table |
| 3 | Main Navigation (tabs, drawers) |
| 4 | MAP Tab (controls, layers, chart types) |
| 5 | Destination Popup |
| 6 | PLATE Tab |
| 7 | PLAN Tab (editor, nav log, actions) |
| 8 | FIND Tab |
| 9 | Drawer Features (Download, Documents, Aircraft, etc.) |
| 10 | Notes Screen |
| 11 | Pro Services |
| 12 | Warnings/Troubleshooting |
| 13 | Data Lifecycle |
| 14 | Quick Feature Path Index |
| 15 | Step-by-Step Use Cases (UC-##) |
| 16 | Resources and Support |
| 17 | Forum FAQ (FAQ-##) |
| AvareX Releases | Changelog at the back of the document; newest version first; last 5 releases only |

## Update Workflow (manual body)

### Step 1: Identify change type

Determine what changed:
- **New feature**: Add to relevant section + update Section 14 path index
- **UI change**: Update control descriptions in relevant section
- **Navigation change**: Update Section 3 + affected feature section
- **Platform availability**: Update Section 2 table
- **New use case**: Add UC-## entry in Section 15
- **Quick Start path change**: Update the matching Quick Start steps

### Step 2: Locate affected sections

Read the relevant manual sections:
```
Read USER_MANUAL.md lines for affected sections
```

Cross-reference with:
- Quick Start — if Direct-To, layers, chart type, FIND, plates, or CSUP changed
- Section 14 (Quick Feature Path Index) - always check if paths changed
- Section 2 (Platform Availability) - if feature has platform restrictions

### Step 3: Apply updates

Follow these conventions:

**Formatting:**
- Use `backticks` for: screen names, tab names, button labels, menu items
- Use **bold** for: action verbs in instructions, important notes
- Use tables for: feature availability, layer descriptions, control lists

**Paths format:**
```
MAP → Menu → Download
PLAN → Actions → Brief & File
```

**Control descriptions:**
```markdown
- **Button name**: what it does
- **Control name** (condition): behavior description
```

**Use case format:**
```markdown
### UC-##: Title describing the goal

Brief description when useful.

1. Step with `UI element` reference.
2. Step with **action** emphasis.
3. Continue numbered steps.
```

### Step 4: Verify consistency

Check these items:

- [ ] Quick Start is immediately after the intro, has a screenshot for each step, covers Direct-To, layers, chart type, FIND, plates, and CSUP, and tells the pilot to download Plates and CSUP for their area
- [ ] AvareX Releases is the last section and lists only the last 5 releases
- [ ] All new UI paths added to Section 14 index
- [ ] Platform restrictions noted in Section 2 if applicable
- [ ] Terminology matches existing manual (e.g., "drawer" not "sidebar")
- [ ] Cross-references between sections are accurate
- [ ] No duplicate UC-## or FAQ-## numbers

### Step 5: Sync what’s new and regenerate PDF

When the user asked to increment the version, first run the tests and screenshot recapture in **Tests and screenshots**, then:

```bash
bash .github/scripts/update-whatsnew.sh
./.cursor/scripts/regenerate_user_manual_pdf.sh
```

When the version did not change, update `USER_MANUAL.md` text as needed and skip tests, screenshot recapture, what’s-new generation, and PDF regeneration.

## Terminology Reference

Use these terms consistently:

| Use | Avoid |
|-----|-------|
| drawer | sidebar, menu panel |
| tab | page, view |
| long-press | long tap, hold |
| popup | dialog, modal |
| layer | overlay (unless overlay is correct) |
| ownship | own ship, aircraft position |

## Quick Update Examples

**Adding a new map layer:**
1. Add to Section 4.5 layer list
2. Describe what the layer shows
3. Note any dependencies (altitude slider, other layers)
4. If the on/off path changed, update Quick Start

**Adding a drawer menu item:**
1. Add to Section 3.2 drawer list
2. Create new Section 9.X with full description
3. Add path to Section 14 index

**Adding a new screen/feature:**
1. Create appropriate section or subsection
2. Include: how to access, what it does, controls
3. Add to Section 14 path index
4. Consider if UC-## example is needed

**Changing navigation:**
1. Update all affected sections
2. Update Section 14 paths
3. Update Quick Start if a first-flight step changed
4. Search manual for old path references

## Do not

- Change `pubspec.yaml` `version:` from this skill unless the user asked for a version bump.
- Run `flutter test`, integration tests, or screenshot capture after an ordinary change. Do that when the user asks to increment the version, or when the user separately asks to run tests or refresh screenshots.
- Recapture or copy files into `assets/docs/screenshots/` after an ordinary UI change. Refresh those images when the user asks to increment the version.
- Reformat the whole `USER_MANUAL.md`.
- Put **AvareX Releases** at the front of the document.
- Keep more than the last 5 release entries.
- Add a changelog when version is unchanged.
- Hand-write `store/whatsnew/whatsnew-en-US`; always generate it from `USER_MANUAL.md`.
- Write or check in `docs/USER_MANUAL-X.Y.Z.pdf`. The website manual is `docs/USER_MANUAL.pdf` only.
