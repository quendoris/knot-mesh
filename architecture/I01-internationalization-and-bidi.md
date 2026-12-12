# I01 — internationalization and bidirectional presentation

Status: architectural requirements and proposed acceptance plan, not a UI implementation. Independent of the A03 proof repair and R01 network experiments. No new dependencies or runtime changes.

## Core boundary

A protocol action, identity, authorization decision, signed byte sequence, canonical state digest and committed history must not depend on UI locale, text direction, display name, font, calendar, local collation or translated error text. Use typed action identifiers, typed parameters, stable error codes and a separately versioned localization catalog. Choose the canonical wire encoding separately (deterministic CBOR under RFC 8949 is a candidate, not adopted). Render a typed event after verification. UI labels and translated strings are never parsed back into authority-bearing operations. Confirmation UI binds an immutable typed intent including target ID and relevant predecessor; stale intents are revalidated. Localized display can affect human understanding, so semantic independence is not proof of safe UX or correct translations.

Locale is local preference, not network identity, presence or group membership. Switching UI language must not mutate group state, create a transaction, reconnect transport, change keys or require redownloading history. Localization is not automatic translation of conversations. User-authored messages, names and reasons may be authenticated content; preserve their agreed logical UTF-8 bytes, never silently normalize, reorder or translate signed data at display or verification time. Any optional search normalization is a separate derived index, never identity or source of truth. Any normalization policy before signing must be explicit, versioned and agreed. Secrets/password input must follow an explicitly specified encoding policy independent of UI locale; never silently trim, casefold, translate or visually reorder input. No automatic online translation, telemetry or network font fetch as part of rendering.

## Language support

Language tags: BCP 47, e.g. en, ru, ar, he, fa, zh-Hans, zh-Hant. Direction and language are separate settings/metadata. Use Unicode/CLDR locale data for plural categories, dates, numbers and formatting; never concatenate translated fragments or assume plural = singular versus plural. Typed placeholders, named arguments, complete phrases, explicit fallback, catalog schema checks, missing-key diagnostics and independent linguistic review. Translation files are data, not executable code. Pin versions of Unicode/CLDR and rendering dependencies for reproducible acceptance. User-authored language/direction hints optional, not trusted security metadata. No promise to ship every language at launch.

## Full RTL, not reversed strings

Store logical text order. Apply Unicode Bidirectional Algorithm (UAX #9) to presentation; support script shaping, grapheme-aware selection, deletion, cursor movement, wrapping, mixed-direction paragraphs and logical clipboard order. Arabic contextual shaping, Hebrew with embedded Latin names/numbers, Persian, mixed URLs and code, emoji ZWJ sequences and combining marks are acceptance cases. UAX #29 is a baseline for grapheme segmentation, not a substitute for shaping or terminal width handling. Use established shaping/bidi implementations, not a handwritten reversal routine.

UI layout uses logical start/end and explicit directional semantics. Mirror navigation, alignment and directional controls where appropriate; do not blindly mirror media controls, waveforms, fingerprints, code or mathematical notation. Preserve explicit LTR isolation for protocol identifiers and invite tokens. Isolate untrusted inline text from surrounding trusted labels; use direction metadata/structural isolation where supported. Mixed text in a message must not change adjacent message author/time/control layout. Preserve underlying logical text for copying; isolate display only. For untrusted terminal output, render control sequences as inert data (including ESC, OSC and CSI); avoid injecting arbitrary bidi controls into surrounding UI. User messages may legitimately contain bidi controls, so do not delete them silently from authenticated content. Show explicit diagnostic representations where needed. Do not send raw terminal control sequences from remote messages.

Security-critical actions display immutable target identity independently from nickname. Use a stable ASCII fingerprint representation, trusted separate field and unambiguous copy action; do not use a short fingerprint as the cryptographic identity itself. Confusable names, mixed scripts, invisible or override characters, fake separators and newline/control injection need adversarial tests. UTS #39 confusable detection is a diagnostic, not identity equivalence or a reason to reject all non-Latin names. A malicious display name must not impersonate trusted UI, change the target of a click or influence command parsing. Rendering cannot guarantee that a human recognizes every lookalike.

## UI backends

Core returns typed data/events. A presentation adapter localizes messages; layout and shaping are backend-specific. CLI remains a useful diagnostic backend with stable machine-readable output. Full RTL TUI support is a separate capability gate: terminal emulators differ in bidi, shaping, cell widths and selection. Determine actual backend capabilities with tests; offer an explicit limited diagnostic view if necessary, not a false claim of full RTL. Future native/mobile/desktop interfaces should consume the same typed core. Accessibility and IME/composition support are part of acceptance. No UI toolkit selected yet.

## Formal obligations (future module I01)

For fixed semantic state S and typed intent T, varying local presentation P must preserve authorization, typed command, canonical encoding and state transition. Model the renderer as read-only; prove projection invariance under local settings changes, then prove integration/refinement from real event handlers to typed intent. Do not merely prove a theorem by defining the renderer to ignore a parameter and call that a proof of all UI safety. A typed event can have different localized representations without any change to authenticated bytes. User input may intentionally create a different message; this is not an exception to semantic independence, because the typed intent is different. Correct rendering, translation quality, human interpretation, font shaping, input security, actual serialization and implementation correspondence need independent tests. No Lean declaration or proof claimed in I01 yet.

## Acceptance matrix

- Same typed transaction in en/ru/ar/he/fa/zh-Hans plus pseudolocalized long strings and mirrored layout: identical canonical bytes, ID, authorization and resulting state. Use fixed fixtures and deterministic encoding; randomized signature bytes are not required identical unless suite is deterministic.
- Locale change during pending approval, established voice session and offline sync: unchanged target/keys/history, no locale-originated network traffic or state mutation. Revalidate approval against current predecessor.
- Names containing mixed scripts, digits, combining marks, confusables, bidi overrides and terminal controls: safe isolated presentation, correct immutable target, no injection.
- Copy/paste invitation, full fingerprint and multilingual messages across supported backends: exact expected logical payload; no invisible UI-added characters in clipboard.
- Grapheme boundaries, cursor, selection, line wrapping, shaping, input methods and long/plural strings: visual and behavioral tests with native-language review. Real RTL acceptance on actual terminal/device, not screenshots alone.
- Missing catalog, malformed placeholders, unsupported locale and renderer failure: safe fallback or explicit error; no authorization bypass.
- Offline operation: no locale data, fonts or translation sent to an external service by default.

## References

- W3C Internationalization Best Practices for Spec Developers: https://www.w3.org/TR/international-specs/
- W3C RTL authoring guidance: https://www.w3.org/TR/i18n-html-tech-bidi/
- Unicode UAX #9: https://www.unicode.org/reports/tr9/
- Unicode UAX #29: https://www.unicode.org/reports/tr29/
- Unicode UTS #39: https://www.unicode.org/reports/tr39/
- Unicode CLDR: https://cldr.unicode.org/
- BCP 47 / RFC 5646: https://www.rfc-editor.org/rfc/rfc5646
- RFC 8949, deterministic encoding: https://www.rfc-editor.org/rfc/rfc8949

Initial language set, UI toolkit, catalog format, locale data version, normalization profile and wire encoding remain undecided. This contract sets separation requirements without making those implementation choices.
