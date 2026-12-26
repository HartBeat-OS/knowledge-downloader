# v1.8.4 RC8 — development candidate (build 10882)

- Fix the RC7 small-display clipping regression by replacing the nested model-manager sheet with a movable, resizable native window.
- Fit the frame to the visible screen on display changes. Scroll hardware, model list, progress and expanded Advanced Options; keep Verify & Use/Download and Close/Cancel in a fixed footer.
- Return to Settings after safe dismissal or successful existing-model activation. Prevent concurrent harvesting while the manager is open; preserve the running-operation close guard.
- Keep RC7 readable naming and bundled test media. Public stable remains v1.8.3.

# v1.8.4 RC7 — development candidate (build 10881)

- Use readable titles for new direct-download and local-media folders, with (2), (3), etc. for collisions; never reuse prior direct-download folders. Preserve the extractor source ID in a sidecar when available.
- Use capture date/time and numbered stems for new screenshots; keep all selected derivatives together. Use transcript (2).md and numbered captions for duplicate outputs. Existing artifacts remain intact.
- Bundle original MP3 and AIFF speech samples, reference wording and a first-time installation test linked in the in-app setup guide.
- Retain RC6 model-manager and hover improvements. Candidate only; public stable remains v1.8.3.

# v1.8.4 RC6 — development candidate (build 10880)

- Whisper Model Manager: automatically dismiss after successful verification and activation of an already installed listed model; errors remain visible. Rename Done to Close. Move automatic discovery and existing file selection into collapsed Advanced Options with descriptive labels. Preserve download approval, existing model selection, verification, and file handling. Update version-matched setup and in-app instructions.

# v1.8.4 RC5 — development candidate (build 10879)

- Use a deeper lime green and rich orange on hover for URL Video + Audio + Transcript and Podcast/Radio/System Audio Capture + Transcript. Keep the normal colors, black labels, icons/checkmarks and the other four action hover shades unchanged. Both the main selected action and its menu row share the same appearance. Preserve the 0.10-second transition, disabled state and Reduce Motion; no new highlight outline, resize or action changes.

# v1.8.4 RC4 — development candidate (build 10878)

- Extend the existing gold utility-button hover treatment to Destination Parent Folder’s Choose…, URL Paste/Clear and the platform selector. Keep the existing platform selection binding and choices in a native menu, retain the same 146-point control allocation, and show the current platform on its custom label. No hover activation, added highlight box or changes to destination/download behavior. Honor disabled state and Reduce Motion.

# v1.8.4 RC3 — development candidate (build 10877)

- Colored expandable section headers (including Creator Library and its preview), the selected action and all six action menu buttons transition their own fill on hover in 0.10 seconds. Strengthen section tints; brighten black-ink action colors and deepen white-ink colors to preserve readability. No additional outline, sizing change or automatic selection. Respect disabled state and Reduce Motion. Keep RC1/RC2 header and utility button behavior.

# v1.8.4 RC2 — development candidate (build 10876)

- Settings, Change/Close, Instructions and About change their own compact button fill from the normal neutral color to gold on hover, with a contrasting label and a 0.10-second transition. No separate highlight box, outline or size change on hover. Disabled buttons remain muted; Reduced Motion removes the transition. Preserve the RC1 header links and all actions.

# v1.8.4 RC1 — development candidate (build 10875)

- Reuse the existing gold hover highlight and pointing-hand cursor for the main header logo and clickable application title. Preserve the logo homepage destination; open the official public project repository from the title. The version is separate and not clickable. No harvesting changes.

# v1.8.3 — stable source edition (build 10874)

- Promote founder-approved RC20 to stable. Include RC1–RC20 improvements: contextual help for all six actions, measured processing feedback, Intelligent Video Frame Harvester and optional automated Step 3, remembered Finder opening, new AI-Knowledge-Feed-Package.zip filename, clearer mode-specific controls, and refined HartBeat OS invitation and header.
- Stable build identity and update recognition, backup-preserving installer compatibility, and synchronized documentation. No new harvesting engine changes in stable promotion. See [release notes](docs/releases/v1.8.3.md).

# v1.8.3 RC20 — development candidate (build 10873)

- URL Video + Audio + Transcript now instructs users to paste the video URL in Step 2, then click the button below. Keep the shorter numbered instruction for the other actions; allow the longer text to wrap without truncation.
- Rename newly generated knowledge-only ZIPs to AI-Knowledge-Feed-Package.zip; align the ZIP checkbox, progress text, contextual and illustrated help, and documentation. No migration: existing ZIPs, package directories, inner archive filenames and contents remain unchanged.

# v1.8.3 RC19 — development candidate (build 10872)

- Add remembered, initially checked Open destination folder after Step 3. On completed harvesting, automatically open the acquired media folder (for automatic single jobs), the generated package (single local video), or reveal multiple completed packages. Video-output Batch Mode opens the creator library once at a completed batch, never mid-batch. No launch on cancellation, stop, pause, no saved packages or opt-out. Preserve manual Show Packages/Open Library and existing media/output settings.
- Keep this UI preference outside the package manifest. Propagate explicit cancellation status and test completion policies; no changes to capture, transcription, frame selection, ZIP format, or permissions.

# v1.8.3 RC18 — development candidate (build 10871)

- Replace the selected-action caption with 2 > Click/tap on the button below for non-URL single actions, and omit the numeral for URL Video (its download panel is already Step 2). Improve caption contrast and weight in light/dark appearance. Preserve the existing actions, layout logic, processing and preferences.

# v1.8.3 RC17 — development candidate (build 10870)

- Show Direct download setup and Video URL only for URL Video + Audio + Transcript. Other single actions retain a numbered Step 2 action area with no unrelated download controls. Screen Capture retains the shared remembered automatic Step 3 option beneath its action and help. Preserve contextual Step 3, Batch Mode and all six How It Works guides.
- Isolate recording source attribution from download state. Manual recording starts with a blank optional source URL; explicit failed-download fallback prefills only that failed URL. Recording source edits never overwrite the download form.
- Update guides and build/install identity; preserve stable v1.8.2 and existing media processing, permission policy and storage.

# v1.8.3 RC16 — development candidate (build 10869)

- Standardize the feature name as Intelligent Video Frame Harvester, selected action as Local Video — Intelligent Frame Harvester, and start command as Harvest Video Frames. Align help, progress copy, illustrated instructions, About and current README/user guide. Retain technical extraction terminology, original branding tagline and all existing extraction behavior.

# v1.8.3 RC15 — development candidate (build 10868)

- Place the Local Video How It Works link beneath Change like the other Single Mode actions. Remove the duplicate link beneath Choose Videos for Local Video only; retain the separate Step 3 help in other workflows. No extraction or capture behavior changes.

# v1.8.3 RC14 — development candidate (build 10867)

- Add independent contextual How It Works help for Screen Capture + Audio + Transcript, Podcast/Radio/System Audio Capture + Transcript and Screen Shot. Describe capture modes, native frameworks, media processing, optional narration/transcript/clipboard, output folders, local processing, access/privacy, timing and accuracy limitations. Update Instructions.
- No actual capture, transcription, background-removal, clipboard, permissions, storage or workflow changes. Stable v1.8.2 unchanged; native and founder visual acceptance pending.

# v1.8.3 RC13 — development candidate (build 10866)

- Add contextual How It Works link for URL Video + Audio + Transcript and modeless help with supported sources, yt-dlp, FFmpeg/FFprobe, caption-first/local Whisper, library outputs, optional automatic Step 3, timing, authorized use and limitations. Match user guide.
- No acquisition, transcription, extraction, storage or permissions changes. Stable v1.8.2 unchanged; native and founder visual acceptance pending.

# v1.8.3 RC12 — development candidate (build 10865)

- Add contextual How It Works link under Local Media — Generate Transcript Only and an independent scrollable, resizable help window with format examples, local FFmpeg/Whisper pipeline, Markdown output, privacy, timing and accuracy guidance. Update the user guide.
- No transcription, media compatibility, capture, storage, or workflow changes. Stable v1.8.2 unchanged; native and founder visual acceptance pending.

# v1.8.3 RC11 — development candidate (build 10864)

- Change automatic Step 3 checkbox wording to “Automatically Run Step 3 after video is harvested”; Batch Mode reads “Automatically Run Step 3 after each video is harvested.” Align user guide.
- Copy only; existing conditional visibility, remembered default-off preference, successful-save trigger, and extraction behavior unchanged.
- Stable v1.8.2 unchanged; native build and founder acceptance pending.

# v1.8.3 RC10 — development candidate (build 10863)

- Center the actual visible multitool artwork within its hover highlight; preserve the existing 80×95 pt artwork and 15° tilt. Restore compact header width and prevent the Batch Mode label from wrapping.
- Preserve RC9 feedback/share spacing and parent-folder wording. No capture, extraction, storage, links or permission changes.
- Stable v1.8.2 unchanged; native build and founder visual acceptance pending.

# v1.8.3 RC9 — development candidate (build 10862)

- Add spacing between the feedback hover highlight and logo, enlarge the multitool hover target without changing artwork size or tilt, and center the existing share glyph in an expanded hover target with clearance below.
- Destination Parent Folder now says “Parent folder is remembered.” Existing routing, permissions, settings, links, and capture/extraction behavior are unchanged.
- Stable v1.8.2 unchanged; native and founder visual acceptance pending.

# v1.8.3 RC8 — development candidate (build 10861)

- Contextual Step 3 for the two video-acquisition actions, video-output batch, and new Local Video — Intelligent Frame Extraction action. No Step 3 for audio, transcript-only or still-image actions. Unnumbered donation panel with bundled branded red-heart icon and Love this FREE App? Pay it forward.
- Opt-in default-off remembered automatic handoff after successful video acquisition; snapshot saved Step 3 settings at start, reuse transcript/cues, maintain shared progress, keep original media on extraction failure. Batch processes newly committed videos serially; pause/stop after current item. No provider inference or new dependencies.
- Stable v1.8.2 unchanged; native and founder acceptance pending.

# v1.8.3 RC7 — development candidate (build 10860)

- Rename section 3 to Intelligent Video Frame Extraction, the start action to Extract Video Frames, and the help window to How Intelligent Video Frame Extraction Works. Align README, About and instructions. Visual knowledge remains the purpose and output of the feature.
- No extraction engine, timer, capture, platform support or dependency changes. Stable v1.8.2 remains unchanged.

# v1.8.3 RC6 — development candidate (build 10859)

- Use platform-neutral wording (“your computer,” “your local computer,” “supported computer”) in visual knowledge help, processing timer, model memory guidance, audio-capture descriptions, permission prompt, illustrated instructions and general product documentation.
- Preserve explicit current Apple Silicon/macOS compatibility, platform-specific setup/permission explanations and native technical dependencies. No cross-platform development or changes to processing behavior. Stable v1.8.2 remains unchanged.

# v1.8.3 RC5 — development candidate (build 10858)

- Add the “Go Beyond Prompting / Feed Your AI with Visual Knowledge” opening to How It Works and document the prompt + transcript + selected images workflow, including silent/slide-only media. Explain that supported local extraction uses no AI provider tokens while later use with an external AI may incur charges. Avoid universal video capability or guaranteed quality/savings claims.
- Retain existing RC4 accuracy, hardware guidance, timer and all processing behavior. No changes to dependencies. Stable v1.8.2 remains unchanged.

# v1.8.3 RC4 — development candidate (build 10857)

- Expand How It Works with a clear distinction between sampled frames and saved images, the one-hour/40-slide example, extraction modes, sensitivity guidance, snapshot safeguards and an illustrative hands-on time comparison (not a tested speed benchmark).
- Add estimated human time saved to the shared timer during measured visual analysis or Whisper transcription: covered media time at 1× minus elapsed current-stage time, clamped at zero, hidden for unknown/stale progress and unrelated stages. Do not combine stages or claim measured labor.
- Explain hardware-dependent local processing time in the timer and How It Works, with practical guidance to wait, reduce competing workloads or consider faster hardware for frequent large jobs.
- Show a prominent accuracy notice for all visual extraction modes in the panel and How It Works: some meaningful material may be missed; verify against original media.
- Preserve RC3's extraction, ETA and capture behavior. No dependency changes. Stable v1.8.2 remains unchanged.

# v1.8.3 RC3 — development candidate (build 10856)

- Add a conspicuous How It Works link below Choose Videos, opening a native resizable and scrollable offline explanation of frame extraction, OCR, selection modes and image/ZIP outputs.
- Add a pinned shared processing panel with monotonic elapsed time, current stage, available media duration, measured progress and conservative stage-only ETA. Insufficient/stale progress shows an honest waiting state; no simulated total percentages or countdowns.
- Instrument yt-dlp current-stream downloads, FFmpeg processing, local Whisper progress, batch item/index stages, visual samples and image export. Archive compression and unknown external-tool progress retain live elapsed time. Model Manager also uses the shared panel.
- Preserve recording timer/stop controls, pause/stop/cancel boundaries, original media, previous invitation and links, local processing and existing dependencies. Native build and founder GUI/runtime acceptance required; stable v1.8.2 remains unchanged.

# v1.8.3 RC2 — development candidate (build 10855)

- Distinguish the FREE standalone Knowledge Harvester from the broader HartBeat OS Business AI Appliance vision in the multitool invitation, with the approved origin story, separate sections and a gold divider.
- Place the original CrowdBuild artwork with the broader vision; retain all five full-size artwork viewers and the mission example.
- Correct the invitation's architect attribution to https://hartbeatos.com/about/ (matching About); preserve all other destinations.
- Retain enlarged Share icon from RC1, native resizable windows and all previous capture behavior. Version-match the source build and backup-preserving installation. Stable v1.8.2 remains unchanged.

# v1.8.3 RC1 — development candidate (build 10854)

- Enlarge the main-header Share This FREE App icon from 17 to 24 points, expand its clickable area from 28 × 24 to 38 × 32 points, and add six points of clearance below the control before the application name.
- Preserve native Share invitation behavior, copy semantics, feedback, capture workflows, permissions and dependencies. Public stable v1.8.2 remains unchanged; no new platform work.

# v1.8.2 — stable source edition (build 10853)

- Promote RC3 to stable release without a candidate marker. Preserve the tested single editable Share Message workflow, greeting, compatibility note and visible public repository URL; retain existing capture and local processing features.
- Version-match setup, About, README and release notes; support verified upgrades from RC1–RC3 and stable reinstall with the existing backup and consent policies.
- Apple Silicon remains the only supported platform. Intel Mac, Windows and Ubuntu development is deferred pending platform quality and founder authorization. No new dependencies, permissions or paid processing services.

# v1.8.2 RC3 — development candidate (build 10852)

- Update the default share message to clarify that the free app is for Apple Silicon Macs (M1 and newer), not currently Windows or mobile devices. Preserve the visible download URL, greeting, editable text, and single Copy Message workflow from RC2.
- Version-matched docs/tests and backup-preserving installer verification; RC2 accepted for upgrade. No other runtime changes.

# v1.8.2 RC2 — development candidate (build 10851)

- Founder feedback from RC1: simplify the Share window to one editable complete message beginning with “Hi there!” and containing the public GitHub URL. Copy Message copies exactly what is displayed; no hidden suffix or separate copy-link action.
- Remove the separate native share-service menu and repository navigation from this popup in favor of manual paste into the user's chosen sending app. Keep instructions outside the copied text. The editor scrolls independently of the fixed copy button; preserve the standard Close control, resizing, and existing feedback/capture behavior.

# v1.8.2 RC1 — development candidate (build 10850)

- Add a native Share icon above the main application name and a matching entry in About. Open one independent movable, resizable window with the public GitHub link, editable invitation, Copy Link, Copy Invitation & Link, native Share menu and GitHub browser link. No automatic clipboard replacement, recipient selection, network access or submission.
- Share only the invitation text and public repository URL; no capture, private files, analytics or new dependencies. Sharing services depend on the configured Mac. Existing feedback stays separate. Candidate installer retains backup and permission policies. Stable v1.8.1 is unchanged.

# v1.8.1 — stable source edition (build 10849)

- Founder-approved RC30 features, promoted to stable source with no candidate marker. The stable installer recognizes earlier supported releases and RC1–RC30, preserves backups and verifies the local bundle.
- Creator Library batch mode with experimental YouTube/TikTok profile support and local media transcription; source metadata, creator indexes and safe resumable outputs.
- Intelligent Visual Knowledge Extraction with local OCR, numbered snapshots, timestamped transcripts and knowledge-only ZIP packages.
- Improved capture controls, animated recording confirmation and elapsed time, configurable screenshot formats, two local background removal modes and opt-in clipboard/Finder actions.
- Illustrated instructions; resizable help, About and invitation windows; full-size artwork viewer; unified HartBeat OS message and optional platform-neutral feedback chooser.
- Developer-facing README, illustrated community invitation, contribution guidance, version-matched setup and release notes. No changes to tested media/capture runtime behavior from RC30.

# v1.8.1 RC30 — development candidate

- Build 10848. Replace the Trustpilot-only link with a platform-neutral Share Feedback button above the main logo, retaining five gold outline stars as an invitation rather than a rating.
- A small independent native chooser offers Review on Trustpilot (homepage pending verified profile), Star on GitHub (repository), and Report a Bug or Suggest a Feature (public GitHub Issues). Return to the chooser to use both platforms; Close, Escape, or the native close control dismiss it. About opens the same chooser.
- No automatic browser launch, feedback collection, review submission, selected rating, incentive, or repository settings changes. The chooser follows existing auxiliary-window cleanup on capture and busy operations.

# v1.8.1 RC29 — development candidate

- Build 10847. Add a native, optional feedback link above the main window logo with five outlined gold stars, “How useful is this app?” and “Share feedback on Trustpilot.” No star score, award claim, selected rating, incentive or review submission.
- Temporarily open the public Trustpilot homepage only on user click; switch to a verified profile-specific destination when available. Keep the existing HartBeat OS homepage logo link independent. Disable the review link while the app is busy.
- Preserve RC28 informational windows, original illustrations, capture behavior and preferences.

# v1.8.1 RC28 — development candidate

- Build 10846. Enlarge the invitation and About header logo by 25% (180×56 to 225×70 points), without altering the main window logo or original image.
- About, Instructions, Setup & Installation, Software & Dependencies and Credits & Licenses are independent, movable, resizable native windows with fixed Close controls, Escape support and a reserved scrollbar gutter. One window per page, with independent navigation from About and Settings; repeated clicks focus the existing window.
- Software & Dependencies now scrolls as one page, has fixed Refresh/Close controls and adapts its layout at narrow widths. Settings dismisses before opening a reference window, and media operations close auxiliary windows. Capture and Whisper settings dialogs remain unchanged.
- The About architect attribution links to https://hartbeatos.com/about/; the invitation's attribution and existing business/CrowdBuild links are preserved.

# v1.8.1 RC27 — development candidate

- Build 10845. Both the invitation and About use a common fixed header with the logo, gold “Envisioned by One. Built by Many. Used by All.” motto, and Close button. The motto wraps at narrow widths and is no longer repeated in the attribution footer.
- Shared headline: “Go Beyond Prompting. Feed Your AI with Harvested Knowledge. Create Better Anything.” Retain “Good Input = Good Output.” and the approved Harvest/Extract/Organize/Empower philosophy.
- Keep the RC26 full-size image viewer, all original assets, links, credits, capture engines, preferences and library behavior.

# v1.8.1 RC26 — development candidate

- Build 10844. All five invitation illustrations open in a separate native, movable, resizable viewer with original-resolution artwork, Fit and 100% scale options, and a visible X close control.
- Close with X, Escape or the native red window button; return to the same invitation and scroll position. One viewer at a time; closing the invitation or starting a harvesting action closes the viewer.
- Preserve all existing illustration assets, approved wording, links, capture behaviors and settings. No network fetch or resampling of the source file.

# v1.8.1 RC25 — development candidate

- Build 10843. Illustrate Genie, Maestro and Skilled AI Beats with original founder-approved artwork in the mission cards; add HartBeat OS in Action below the sequence. Preserve the movable/resizable window and scrollbar safety.
- Update Skilled AI Beats subtitle to Your Skilled AI Doers Army. in invitation and About.
- Bundle four exact WebP files; verify file hashes and decode at original dimensions in the native build. No harvesting behavior changes.

# v1.8.1 RC24 — development candidate

- Build 10842. Replace the locked invitation sheet with a normal movable, resizable independent macOS window with title bar and standard controls.
- Add a permanent internal scrollbar gutter, responsive stacked layout at narrow widths, viewport-constrained initial size and explicit scroll-to-top on first open.
- Close invitation before harvesting or other panels open; repeated clicks focus an existing window. Approved artwork, taglines and links unchanged.

# v1.8.1 RC23 — development candidate

- Build 10841. Click the multitool illustration to open an optional, native, scrollable invitation with the founder-supplied artwork, new branding and business/CrowdBuild links.
- Refresh About with approved taglines, architect attribution, “Envisioned by One. Built by Many. Used by All.”, CrowdBuild message and an illustrative AI mission. Preserve existing update checks, help, credits and notices.
- No changes to capture, clipboard, transcription, media storage or visual extraction.

# v1.8.1 RC22 — development candidate

- Build 10840. Enlarge the original multitool illustration by 25%, tilt it 15° clockwise and reserve the same header height; unchanged application artwork and window width.
- Native screen recording menu-bar indicator pulses red once per second, with monotonic elapsed time and preserved microphone label. Start only on confirmed recording; stop the pulse/timer on saving or failure; retain retry warning if macOS cannot confirm stop. Respect Reduce Motion with a steady dot.
- No GIF, dependency, capture engine, screen-shot, or standalone audio capture changes. Add timing and source lifecycle tests and update instructions.

# v1.8.1 RC21 — development candidate

- Build 10839. Add an original transparent HartBeat OS red/gold/silver multitool illustration between the logo and Batch Mode/Settings controls; hover tooltip explains the metaphor.
- Keep the compact window width and height policy, original app icon and existing controls. Adjust the logo frame slightly to reserve space for the badge. Include and verify the PNG resource in the build and installer.
- No change to screenshots, background removal, recording, Creator Library, transcription or other processing.

# v1.8.1 RC20 — development candidate

- Build 10838. Add **Automatically copy screen shot to clipboard** as an independent, remembered opt-in checkbox. Unchecked by default (including upgrades); disabled never accesses or writes the clipboard.
- Copy original lossless PNG only when requested and at least one file saves successfully. Distinguish skipped copying from copy failure; Finder preference unchanged.
- Update illustrated instructions and version checks; add coverage for all seven output combinations with copying enabled and disabled.

# v1.8.1 RC19 — development candidate

- Build 10837. Removed Automatic screenshot background removal; Graphics is now the default, including when restoring an obsolete Automatic preference. Photos remains available and explicit choices are remembered.
- Replaced the background mode popup with mutually exclusive radio buttons in an owned screenshot options sheet. Restore the main window on cancellation, permission failure and completed capture.
- Keep local processing, original PNG/JPG output, clipboard and optional Finder behavior. No changes to the specialized removal algorithms or stable release.

# v1.8.1 RC18 — development candidate

- Build 10836. Three local screenshot background removal modes: Automatic (conservative flat graphics detection, otherwise Vision), Logos, Graphics & Illustrations (perimeter-connected removal and narrow edge de-matting), Photos, People & Objects (Vision plus bounded original-pixel alpha and color refinement).
- Remembers mode on confirmation; choices disabled when removal is unchecked. Original capture dimensions, selected formats, filename stem, clipboard, Finder, failure reporting and prior settings preserved. No extra dependencies, model download or service fee. 24 MP background-removal limit; no silent resizing. Native synthetic regression fixtures and acceptance plan.
- Quality is heuristic; enclosed genuine holes, crowded scenes and fine low-contrast details may require manual editing. Actual image quality and M1 performance remain pending.

# v1.8.1 RC17 — development candidate

- Build 10835. Replace the wrapped Instructions folder code block with five native illustrations, full-width expandable folder examples, current configured library path, file-purpose guide, and in-sheet jump navigation. Clarify single vs batch paths and visual ZIP contents. No changes to capture, storage or processing.

# v1.8.1 RC16 — development candidate

- Build 10834. Screen Shot offers independently selectable PNG, JPG and AI Background Removal — Transparent PNG; confirmed choices remembered, default PNG only.
- One capture, matching filenames, local Apple Vision foreground segmentation, transparent PNG with original dimensions. Original PNG copied regardless of selected output; individual failures reported without deleting successful outputs. Preserve optional Finder opening.

# v1.8.1 RC15 — development candidate

- Build 10833. Add native Open destination folder after capture checkbox in the Screen Shot dialog. Initially unchecked, remembers the last confirmed choice, applies to both still-capture modes.
- Open the exact Screen Shots folder in Finder only after successful save and window restoration, regardless of clipboard result; report if Finder cannot open. No Finder launch on cancellation/save failure. Preserve RC14 clipboard behavior.
- Add native preference and folder-opening regression tests without launching Finder during automated testing. Stable v1.8.0 unchanged.

# v1.8.1 RC14 — development candidate

- Build 10832. Rename the pink action to Screen Shot; preserve its saved selection, full-screen and selected-region capture modes.
- After a successful PNG save, copy the actual PNG data to the macOS clipboard and show the paste-ready status. Save errors and cancellation do not copy; a clipboard write failure retains the saved PNG and reports the partial success. No automatic paste or network transfer.
- Add isolated native clipboard and save-before-copy regression tests. Stable v1.8.0 unchanged.

# v1.8.1 RC13 — development candidate

- Build 10831. New still-image screenshots save in Screen Shots. Screen Capture (video recordings) and Audio Captures are unchanged.
- Update the capture dialog, save status, README and in-app instructions. Never rename, merge, migrate or delete existing ScreenCaptures folders.
- Add destination regression coverage for the new folder, reuse, old-image preservation and file/symlink collisions. Stable v1.8.0 unchanged.

# v1.8.1 RC12 — development candidate

- Build 10830. User-chosen master folder; fixed HartBeat_OS_Knowledge_Harvester_Library child for all new knowledge outputs. Show both master and fixed library name. Avoid double nesting and preserve existing files.
- Local single-file transcription saves inside the fixed library, beside existing library media or in a distinct Local Media folder, without overwrites. Refuse missing masters, file collisions and substituted library symlinks.
- Preserve existing capture, creator, visual extraction and Settings workflows. Stable v1.8.0 unchanged; native UI acceptance pending.

# v1.8.1 RC11 — development candidate

- Build 10829. Move local Whisper model management, readiness and Refresh to Settings in both modes. Retain model verification, downloads, manual selection and all media functions.
- Five daily media actions remain. Legacy stored Whisper action falls back to URL download without starting; all five other selections and saved model paths are preserved. Missing-model guidance directs to Settings.
- Preserve original tests, update action preference tests and strengthen source checks for Settings-only placement.
- Stable v1.8.0 unchanged; runtime acceptance pending.

# v1.8.1 RC10 — development candidate

- Build 10828. Full-width clickable, color-coded numbered section headers shared by Single and Batch Mode, including the nested review section. Expanded controls remain independently interactive.
- Batch Mode starts unchecked every fresh launch; last single action and other saved preferences remain intact.
- Initial Whisper model discovery runs off the main UI thread; later explicit refreshes retain existing behavior. Add compact interface source policy checks; preserve all previous tests, permission and signature checks.
- Stable release remains v1.8.0; RC10 requires founder runtime acceptance.

# v1.8.1 RC9 — development candidate

- Build 10827. Move visual-panel disclosure state into the existing observed presentation object rather than the SDK-dependent State macro. Preserve collapse-on-recording behavior and the SwiftUI binding.
- Add a source compatibility guard; keep every existing test and warnings-as-errors compilation.
- Adopt approved tagline: Harvest. Extract. Organize. Empower. Recommend the official Git checkout after the earlier browser-archive execution failure. No security bypass, identity change, or media migration.
- Stable v1.8.0 remains unchanged; RC9 requires native installation and runtime acceptance.

# v1.8.1 RC8 — development candidate
- Complete the public name change to HartBeat OS Knowledge Harvester, including the renamed public repository, named source ZIP and extracted folder, release/update links, icon resource filename and new app backup directory.
- Build 10826; preserve existing app identity and recovery checks. Do not migrate or delete media, models, settings, or previous backups. Keep v1.8.0 as the stable release while RC8 is tested.
- Retain all RC7 features and knowledge-only ZIP behavior.

# v1.8.1 RC7 — development candidate
- Rename the application to HartBeat OS Knowledge Harvester, including its window/header, About, setup and instructions.
- Install at the renamed Applications path; verify the new display name and build 10825. Back up recognized previous Harvester, Knowledge Downloader and Video Downloader application bundles from system and user Applications directories; preserve original backup labels for recovery.
- Keep bundle identifier, executable name, preferences, update endpoint, logo and icon, backups, media library and model locations unchanged. No data or settings migration or deletion.
- Retain all RC6 knowledge-only ZIP functionality.

# v1.8.1 RC6 — development candidate
- AI Knowledge Package ZIP restricted to curated Markdown, hashtags.txt, source-url.txt and chronological JPEG snapshots.
- Include available description and timestamped subtitle cues as Markdown; preserve full local metadata, SRT and selected image format outside the ZIP.
- Verify the actual entry list and archive integrity; synthetic fixture checks for excluded files and genuine JPEG conversion.
- Existing libraries are never deleted or migrated automatically. Build 10824.

# v1.8.1 RC5 — development candidate
- Collapsible Intelligent Visual Knowledge Extraction post-processing in Single and Batch Mode; remembered Intelligent, Fixed Interval and Hybrid options, sensitivity, OCR, image format and ZIP.
- Chronological snapshot filenames and actual timestamp index; preserve authorized source metadata and existing transcripts, optionally create local timestamped SRT. Visual-only fallback with status when speech unavailable.
- Distinct output folders, no original media copied into ZIP; verify ZIP integrity. Local on-device heuristics/OCR, no cloud or LLM model. Automated synthetic video and selection tests.

# v1.8.1 RC4 — development candidate
- Default output folder for new installations: HartBeatOS-Knowledge-Library; keep saved destinations and existing files unchanged.
- Save verbatim source description and deduplicated published hashtags as separate UTF-8 text files for new creator batch items and direct URL downloads; omit absent fields and preserve existing sidecars.
- Named RC4 source candidate, build 10822; test missing data, Unicode, duplicates and existing sidecars.

# v1.8.1 RC3 — development candidate
- New creator libraries use Destination / Platform / Creator name / Video title; sanitized, bounded components and numbered collisions.
- Full metadata preserves title, description when provided and IDs; stable identity marker supports creator renames.
- Recognize validated RC1/RC2 receipts without modifying or duplicating previous files. Include links to earlier transcripts in the new index.
- Named RC3 source snapshot, exact candidate build 10821 and RC1/RC2 upgrade checks.

# v1.8.1 RC2 — development candidate
- Default to online creator profiles; choose a platform or paste the URL and detect YouTube/TikTok automatically.
- Add experimental TikTok creator-library scanning and item acquisition; distinguish unavailable platform batch options.
- Show the input-folder chooser only for existing local media. Separate destination remains the output location.
- Sort the inspected set before selecting the requested number of items; timestamp ordering within the same date.
- Installer accepts the verified prior RC1 installation and checks the exact RC2 bundle (10820).

# v1.8.1 RC1 — development candidate

- Add remembered Batch Mode checkbox beside Settings and a separate collapsible Creator Library workspace.
- Local folder batch transcription and experimental authorized YouTube channel/playlist processing (100-entry scan cap).
- Explicit scan/preview/start, output selection, verified receipts, pause/stop between items and chronological index. Native acceptance pending.

# Changelog

## 1.8.0 — source edition (build 10818)

- Compact expandable interface and remembered action; direct-download platform selector.
- Region, full-screen and window recording with optional cursor and microphone; local audio and speech transcript.
- Podcast/radio/system audio recording, optional speech transcription, no video required.
- Full-screen and selected-region PNG screenshots.
- Local media transcription and Whisper model management.
- Version-aware About page, GitHub update check, instructions, dependency diagnostics, credits and licenses.
- Source-only installer with backups, scoped ad-hoc permission refresh, and automated pre-build checks.
- Voluntary Unity & Peace project link. Payment integration is not enabled.

Limitations: Apple Silicon; macOS 15+ recommended for capture. The source builds locally and does not include a commercially signed/notarized binary, media tools or models. Platform downloads may change or fail; transcriptions must be checked. RC17 functional acceptance relied on founder-reported outcomes; dedicated model-manager operations, direct URL regression and several edge cases were skipped. Fresh installation and the final build require verification. Creator Library batch operations are planned for a later version and are not included.
