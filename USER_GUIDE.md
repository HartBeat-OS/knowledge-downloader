# Instructions — HartBeat OS Knowledge Harvester v1.8.1 RC19

## From media to reusable knowledge

Harvest. Extract. Organize. Empower.

<!-- illustration:overview -->

Turn authorized media into organized text, recordings and useful visuals. Review sources before using the results for research, content, design or AI skill development.

## Get started

Each launch starts in Single Mode (Batch Mode unchecked). The numbered, full-width colored headers expand or collapse when clicked anywhere: 1 Destination Parent Folder (blue), 2 Direct download setup or Creator Library (green), 3 Intelligent Visual Knowledge Extraction (purple), and 4 Love our FREE App? (gold/amber, optional). The arrow shows open/closed state. The selected action still remembers the last choice and requires an explicit click to start. A running job can disable unrelated controls; stop or finish it before changing mode or destination.

Choose **Change** beside the selected action to expand the action list; select one of the five actions. The compact interface remembers the last selected action, collapses the list, and never starts a download or capture just because you select an action or reopen the app. Click the colored action to begin. Expand **Destination Parent Folder** to choose the master folder (default ~/Downloads). The app always creates or reuses its child HartBeat_OS_Knowledge_Harvester_Library. Selecting the branded child itself uses its parent. All new downloads, captures, local transcripts, batch jobs and visual packages are stored inside this library. The master must exist; reconnect missing volumes. Upgrades treat saved custom locations as masters; former default library names use their parent. Existing folders and files stay untouched. Appearance, local Whisper and dependency settings belong under Settings. A legacy Whisper action selection defaults to URL download without starting it.

## Five media actions

<!-- illustration:capture -->


1. **URL Video + Audio + Transcript** — Expand Direct download setup. Paste one supported HTTPS media URL. Select or confirm the detected platform (YouTube, Facebook, Instagram, X, TikTok, LinkedIn, Reddit or experimental Substack). For Instagram, use an individual Reel or Post URL, not a profile or collection. No playlists. The app attempts video/audio extraction and English source captions first, then local Whisper if captions are unavailable and speech audio is present. An audio-only or silent source may not produce all three outputs. Access and availability depend on the source. A URL failure is not permission to circumvent access controls.
2. **Screen Capture + Audio + Transcript** — Enter a recording name, choose or type any source, and optionally include its URL. Choose Selected Region, Full Screen, or Window. Cursor and microphone are off by default; enable either deliberately if desired. Adjust selection and start recording. Play authorized material; stop using the recording control or menu-bar Stop control. Wait for validation, audio extraction and local transcription. Other system sounds may be included. Finish or exit without recording before changing action.
3. **Local Media — Generate Transcript Only** — Choose an existing audio or video file. External media gets a named folder under the library’s Local Media section; media already inside the current library receives a new Markdown transcript alongside it. FFmpeg and a working local Whisper CLI/model are required. Existing media is not replaced. Existing transcripts are not overwritten; subsequent exports use a numbered Markdown filename. No media download or screen recording is needed.
4. **Podcast/Radio/System Audio Capture + Transcript** — Give the recording a name; optionally specify Podcast, Internet Radio, Music, Game, Other, or your own source. Leave Generate transcript (speech) checked for spoken content or uncheck for audio only. Start recording and play authorized sound on your Mac. Stop from the app or menu bar. It records supported system playback, not screen images or the microphone. Other apps and notifications may be audible; mute them first. Protected playback and some output routes may not be capturable. Check actual playback and transcript.
5. **Screen Shot** — Choose Full Screen (the display containing the pointer when you clicked Screen Shot) or Selected Region (adjust the rectangle on a connected display). The app hides before capturing, restores its window afterward, and saves the selected output formats under Screen Shots in the fixed library. Select any combination of **PNG — Original Quality**, **JPG — Compressed Image** (95% encoder quality), and **Intelligent Background Removal — Transparent PNG**. Defaults: PNG checked, JPG and background removal unchecked. At least one format is required; the last confirmed selections are remembered. All selected formats share one capture and filename stem; the transparent version ends in -BG-Transparent.png. Two radio buttons are enabled when background removal is checked. The options are presented in a sheet attached to the app window, rather than a detached popup. **Logos, Graphics & Illustrations** removes similar colors connected to the image perimeter and refines a narrow edge band, preserving enclosed light fills and original canvas size. Use a tight crop with a nearly uniform background; enclosed genuine holes may require separate editing. **Photos, People & Objects** uses Apple Vision foreground segmentation and local edge color/alpha refinement. No model downloads, paid service or image upload. The last confirmed removal mode is remembered (Logos, Graphics & Illustrations initially). Previous Automatic preferences revert to Graphics. Neither mode silently switches to the other. Background removal is limited to 24 million pixels without resizing. Ordinary PNG/JPG capture is unaffected. Results are approximate, not guaranteed; mixed or busy backgrounds, hair and low-contrast lines may need manual editing. Select PNG or JPG as well to retain an original if removal fails. Failures are reported without removing successfully saved formats. If nothing saves, there is no clipboard replacement or Finder opening. The original lossless PNG image is automatically copied to the macOS clipboard; switch to your AI chat (or another app that accepts pasted images) and press ⌘V. Cancelling or failing before the save leaves the clipboard unchanged. If copying fails after saving, the saved files are retained and the status reports the copy failure. This replaces the previous clipboard contents on successful copy; no automatic paste or upload. Check **Open destination folder after capture** to open the actual Screen Shots folder in Finder after either capture mode successfully saves an image. The checkbox is initially unchecked and remembers your last choice when you choose a capture mode; exiting the dialog does not change that saved preference. Finder never opens on cancellation or a failed save. Clipboard copying still occurs regardless of the checkbox. If Finder cannot open, the saved images and clipboard result are retained and the status reports the problem. Existing ScreenCaptures files are left untouched. No audio or transcription.

## Batch Mode — Creator Library (development candidate)
Check **Batch Mode** beside Settings; uncheck to return to the five single-item actions. Expand the green Creator Library panel, choose the platform, enter a creator profile URL or @handle (YouTube channel/playlist or TikTok creator profile), select order, number of items and output, and click Find Creator Videos. Pasting a supported full profile link selects the platform automatically. To transcribe existing audio/video files, choose Local files — transcribe only; only then is the input folder chooser shown. Other platforms are listed as unavailable for batch in RC19. For local folders, the app reads only supported immediate files and generates transcripts without copying or changing originals. Local dates represent filesystem modification dates. For online profiles, the candidate inspects up to 100 source entries (YouTube Videos tab/playlist or TikTok profile); the processing order and number of items apply to that inspected set; this may not cover the complete creator library. Unknown dates are listed last; pinned-first ordering is not implemented. Public accessibility is not permission to download. No cookies or protected content bypass.

Review and deselect any items before starting, confirm authorization, and click Start Selected Batch. Scanning does not download media but does contact the selected source when requested. Local Whisper is required for all outputs. Pause/Stop takes effect after the current item. Resume within the current session or rescan after quitting; completed matching outputs are verified and skipped. A remote failure stops the queue. Failed work remains in hidden staging folders; do not remove it until you have reviewed it. No automatic retry or background resume.

The library is saved under the selected destination / platform / creator name / video title (Local uses the input folder name). Video folders use readable titles, without trailing hashtags when possible; audio and transcript-only remote outputs have descriptive suffixes. Duplicate names gain a numbered suffix. Full metadata retains the original title, description and hashtags when provided, source URL and stable ID; the creator identity marker allows channel renames without duplicating a library. Open Library reveals the creator folder. creator-index.json and knowledge-library.md identify titles, dates and transcript links; batch-status.json and batch-failures.json preserve progress. Earlier RC1/RC2 hashed folders remain untouched, and validated completed receipts are recognized and linked from the new index; they are not copied or renamed. Only successful transcript-only remote jobs remove their newly downloaded temporary audio. Machine-generated transcripts are not verified truth.

### Source description and hashtags

New online Creator Library items and direct URL downloads save the original description as description.txt and published hashtags as hashtags.txt (one per line, case-insensitive duplicates removed). Only available source metadata is saved; plain keyword tags are not assumed to be hashtags. Prior completed items and sidecars are not modified or backfilled. Local media, screenshots and screen/system audio captures do not invent source descriptions or hashtags.

## Local Whisper settings

Open **Settings → Whisper Transcription Model Manager**. The model status and Refresh button are in Settings. Refresh checks readiness; it does not download a model or prove transcription works. Select or download a compatible local speech model. Choose smaller models for speed/disk savings and larger models when your Mac's resources permit. Review the model size, download source and readiness. A detected model is not a tested one; verify with speech.

## Find your saved knowledge

<!-- illustration:library -->

Every new output belongs inside the fixed **HartBeat_OS_Knowledge_Harvester_Library** under your chosen Destination Parent Folder (Downloads by default). Examples are not a live listing. Folder and file names depend on the source, selected output and processing success.

- **Platform** (e.g. YouTube, TikTok): single downloads use Video Title - source ID directly inside the platform; creator batch uses Creator Name → Video Title. Batch indexes are in the creator folder.
- **Screen Capture**: recording folders contain video, audio, transcript and capture/status records when created.
- **Audio Captures**: recording folders contain original CAF, MP3, optional transcript and status records.
- **Screen Shots**: selected PNG, JPG and/or transparent PNG, with matching unique stems.
- **Local Media**: individual external media transcription; source media already inside the library receives a new transcript beside it.
- **Local**: input folder name → media filename for local batch transcription.
- **Visual Knowledge**: external video filename → visual package. For a selected video.mp4 already inside the library, the AI Knowledge Package is instead saved beside that video.

Older folders such as ScreenCaptures are not moved or renamed. New folders appear when needed.

## What each file is for

<!-- illustration:files -->

Capture jobs may retain original media, metadata and status files even if processing fails. Inspect media-status.txt, transcript-status.txt or batch-failures.json where present. Never infer transcription success just from a filename; inspect the transcript and play the media. Machine-generated text may contain errors; verify before using it as evidence.

## Intelligent Visual Knowledge Extraction

<!-- illustration:package -->


Expand the **Intelligent Visual Knowledge Extraction** panel in Single or Batch Mode. Choose up to 20 existing authorized video files, not a creator URL. Pick **Intelligent** (stable visual change plus optional on-device OCR), **Fixed Interval** (1–600 seconds), or **Hybrid** (both). Adjust sensitivity for slide or detailed changes; select JPEG or PNG. The app remembers these settings. Check ZIP and optionally generate a local timestamped Whisper transcript. Existing timestamped transcript or captions are reused when present; a silent video or unavailable Whisper may produce a visual-only package, with the reason in its index. Start explicitly; cancel between extraction steps (a running Whisper/FFmpeg/ZIP command finishes before cancellation). Completed packages are preserved. A library video.mp4 receives a unique AI Knowledge Package subfolder; other local files go under HartBeat_OS_Knowledge_Harvester_Library / Visual Knowledge / video filename. No source is modified. The numbered image filenames and snapshot-index.json record actual video times; knowledge-package.md links images. The ZIP contains only transcript.md, transcript-timestamped.md, description.md, knowledge-package.md, hashtags.txt, source-url.txt and numbered JPEG snapshots, where those source fields exist. Original SRT and JSON remain in the local package; available subtitle cues are represented in Markdown. Selected PNG snapshots remain PNG locally and are converted to JPEG in the ZIP. No MP3, MP4, JSON, SRT or unrelated files enter the ZIP. Both integrity and the exact archive entry list are checked. Maximum 4 hours and 2,000 snapshots per video. Intelligent detection is approximate; static presenter footage, fast transitions, and some subtle diagrams may cause misses or additional images. No LLM or cloud inference, no automatic post-download job in RC19.

## Privacy and troubleshooting

Use only material you are authorized to access, download, record and transcribe. Respect copyright, participant privacy, platform terms and access controls. Local Whisper processes speech on your Mac; direct URL downloading and optional dependencies/models use internet services. Browser authentication is off by default; enabling it allows yt-dlp to use your selected signed-in browser session locally, which may request Keychain access. Do not share cookie files, login tokens or sensitive capture URLs. No cloud transcription is required.

- Missing tool: open Settings > Software & Dependencies and review the setup guide.
- Model detected but transcript missing: verify CLI/model and FFmpeg, inspect the current status file, and retry using Local Media.
- No sound: check that audible supported playback is active, recording permission is granted, and the correct route works; replay the saved recording.
- Permission error: confirm canonical app and version, approve the specific permission in System Settings and follow Quit & Reopen. Do not disable security protections.
- URL download unavailable: confirm authorization, supported source and correct URL; update the relevant tools if needed. Use screen capture only where recording is permitted.
- If recording is in progress, stop it before quitting; wait for processing to finish.

See the installation guide and About > Credits & Licenses for setup, software acknowledgments and license information. Open About to see the installed version/build and the latest verified stable public release. An update link opens the official GitHub release page; no automatic install is performed. If the repository or network is unavailable, retry later. The Love our FREE App? section is optional; it links to Ehsan.ART, but donation processing is not yet configured.
