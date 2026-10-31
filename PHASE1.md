# Grow Phase 1

## Product boundary

Enter one Growth World, record by text, speech, or photo, organize with AI, review or
adjust, save to World, and look back. World is the only root entry. Home Island holds
the daily record entry, recent growth, a simple review entry, and the daily prompt;
domain islands surround it. The first visit each local calendar day shows a
dismissible reminder. It opens the real recorder; it never manufactures a sample
voice transcript.

Removed from the app: Goals, Focus, avatars, levels, skill trees, independent Notes
and AI Insight views, fabricated statistics, and preset demo data. Me/settings remain
available through a small world icon rather than a root tab. Photo attachment stays
lightweight in the record flow and is passed to the review step; it does not become a
separate media library. No external app integrations, widgets, rankings, or
image-generation API are added.

## Data and ownership

- GrowthWorld owns flat Domain, Skill, and Evidence arrays.
- Domain holds id, name, islandStyle, createdAt, and order.
- Skill holds id, domainId, name, and optional parentSkillId. Phase 1 creates flat skills.
- Evidence holds id, skillId, text, and date. Text preserves the user's actual input.
- All reads use these same records, including the result screen and history.
- Confirmation is atomic and deduplicated by draft id. Existing names reuse an island
  or a skill within that island. Eight islands is enforced in the model as well as UI.
- Renaming preserves ids. Deleting an island requires confirmation and deletes only
  its skills and their evidence. The dialog describes this irreversible effect.

The world is atomically saved as JSON in Application Support/Grow/world-v1.json.
A failed load blocks writes to avoid overwriting an unreadable file. A failed save
does not publish a success result or discard the input. The old prototype stored
only fixed, in-memory demo records; these are not imported as personal experiences.

## Islands

Home Island uses the same fixed bundled template as the world center. Every user
domain island uses IslandOverviewView with Skills, Evidence, and Timeline. The shared
WorldScene automatically lays islands out around Home Island, using two side columns
on phones and the same data-driven placement for up to eight islands. Scrolling
handles long names and larger text. There is no drag position stored in the model.

Eight style choices map to the existing finite bundled illustrations. Nature and
health share an asset; creative and generic share an asset. No remote imagery is
generated. A name suggests a style, and the user can override it. Unused prototype
art remains on disk but is excluded from the application target.

## AI and speech

GrowthOrganizer uses Apple's on-device Foundation Models when available on iOS 26+.
It suggests an island and skill together; a new skill is created at the same
confirmation, without a second branch screen. Evidence remains the original text.
The user can change all three fields before saving.

Unsupported devices, older iOS versions, model errors, and Simulator use an explicit
editable fallback with the original input. Simulator model responses are not treated
as real inference. No API key, cloud endpoint, or fabricated fallback classification
is used. Real on-device inference still needs acceptance testing on a supported
iPhone with Apple Intelligence enabled.

Speech uses microphone/speech permissions, AVAudioRecorder, and
SFSpeechURLRecognitionRequest. First tap starts capture, second tap stops and
transcribes; the transcript is editable before organizing. Preparing/transcribing
states prevent duplicate starts. Audio files are temporary and removed afterward.
Real microphone transcription needs a microphone-enabled device test.

## World feedback

The island base image remains fixed. Evidence and skill counts are rendered as small
leaf/sparkle growth markers with a restrained glow on the world view. A confirmed
record also shows the same immediate marker on the result page, so the feedback is
about the world becoming richer rather than a score or level increasing. Long-term
decoration unlocks are intentionally deferred until this core loop is validated.

## Verification

Run the model regression suite:

```sh
DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer xcrun swiftc \
  -module-cache-path /tmp/GrowPhase1ModuleCache \
  Grow/Models/GrowthWorld.swift Tests/Phase1WorldTests.swift \
  -o /tmp/GrowPhase1WorldTests
/tmp/GrowPhase1WorldTests
```

Build the app:

```sh
DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer xcodebuild \
  -project Grow.xcodeproj -scheme Grow -sdk iphonesimulator \
  -derivedDataPath /tmp/GrowPhase1Build CODE_SIGNING_ALLOWED=NO build
```

Manual checks: empty/one/eight islands; add/rename/change template/delete; record,
adjust, confirm, World, Island, History, relaunch; long names and long evidence;
keyboard dismissal; daily reminder dismissal; denied permissions; device speech.
