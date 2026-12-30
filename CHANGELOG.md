## 0.6.6

* Reply to a message: swipe it to the right, or long-press it and pick "Balas". The message waits above the composer and
  is quoted by the next text, photo, video, document, voice note or location. Of several photos sent at once, the first
  carries the quote.
* On the web, an arrow in the corner of the message under the mouse opens a menu with "Balas" and "Salin"
  (`NusaChatMessageMenu`). Swiping works there with two fingers on a trackpad (not in Firefox) or by dragging with the
  mouse; dragging over the text itself still selects it.
* Replies from the agent and in the history show the message they quote. Tapping the quote scrolls to that message when
  it is loaded.
* Quoting needs a bridge that knows `context_message_id` and `reply_to`; an older one sends the message without its
  quote. `NusaChatPage(replies: false)` turns replying off.
* `ChatMessage.replyTo`, `NusaChatMessageData.onReply` and `onQuoteTap`, and the `NusaChatQuote`, `NusaChatReplyBar` and
  `NusaChatSwipeToReply` widgets keep replies in custom builders. Restyle quotes with the `myQuote*`, `agentQuote*` and
  `quotedHighlightColor` fields of `NusaChatTheme`.

## 0.6.5

* Agent messages show the name of who sent them (the bridge's `sender_name`), and show it again when the sender
  changes. `NusaChatStrings.agentName` is shown when the bridge gives no name and for automatic replies (`BOT`). Custom
  builders get it from `ChatMessage.senderName` or `NusaChatStrings.senderName(message)`.
* The attachment menu opens above the composer when the chat is shown in a panel with its own `Navigator`, such as a
  floating chat on the web. It opened at the bottom left of the whole page.

## 0.6.4

* Links in messages and captions (`https://…`, `www.…`, `nusa.id/promo`) are underlined and open with a tap. Restyle
  them with `NusaChatTheme.myLinkStyle` and `agentLinkStyle`; `NusaChatMessageText` and `NusaChatMessageData.onLinkTap`
  keep them in a custom `bubbleBuilder`.
* Web: message text can be selected and copied like on any page, in place of the long-press copy menu.

## 0.6.3

* Enter to send: Enter on a physical keyboard sends (a computer, or a keyboard on a phone or tablet), and Shift+Enter
  makes a new line. The phone's on-screen keyboard keeps making new lines.
* `NusaChatPage.enterSends`: every Enter sends, the on-screen one too; in the apps the keyboard shows a Send key
  instead of the new-line key. Also on `NusaChatComposer`, for a custom `inputBarBuilder`.
* Embed: `enter=1` in the iframe URL turns on `enterSends`.

## 0.6.2

* Camera: opens on a camera without zoom or torch, such as a webcam (the spinner never ended), comes back after the app
  or the page was inactive, and on the web its preview keeps the shape of the video.
* Default texts: `NusaChatStrings.agentName` is now "Customer Service" and `previewTitle` "Kirim ke Customer Service".
  Set both to show your own name.
* README: how to embed the chat in any website with an `<iframe>`. The example has the page to start from
  (`example/lib/embed.dart`, styled and pointed at a website by its URL) and a landing page
  (`example/web/landing.html`).

## 0.6.1

* Brings 0.5.1 (web support) and 0.5.2 (`NusaChatConfig.clientVersion` for Naila) into the 0.6 line, so one version
  has videos, web and Naila. Videos stay Android and iOS only: on the web the attachment menu has no "Video", and a
  video from the agent plays in the viewer straight from its URL.
* Slash commands: typing `/` in the composer lists the website's commands (`GET /v1/widget/{website_id}/commands`)
  above it, each with its description, narrowed down as the visitor types. Tapping one puts it in the composer for
  the visitor to send. Past `NusaChatTheme.commandMaxHeight` the list scrolls, with a scrollbar and a fade at the
  bottom while more commands are below. The list is loaded once when the chat starts; when the request fails or
  returns no commands, nothing is shown. Turn it off with `NusaChatPage(commands: false)`.
* Styling: `NusaChatTheme.commandColor`, `commandBorderColor`, `commandTextStyle`, `commandDescriptionStyle` (all
  optional, following the composer when null) and `commandMaxHeight`; or replace the list with
  `NusaChatPage.commandSuggestionsBuilder`. New: `ChatCommand`, `NusaChatCommandSuggestions`.

## 0.6.0

* Videos: "Video" in the attachment menu picks one video from the system photo picker (no permission needed). It is
  trimmed to at most 1 minute 30 seconds on `NusaChatVideoTrimPage`, compressed on the device (H.264, up to 720p and
  30 fps, so the longest clip stays under 15 MB), then captioned and sent. On Android a whole video that already is
  H.264/AAC MP4, up to 720p and under the limit, is sent as it is, and the plugin's own encoder uses a constant bitrate,
  because Android raises a low variable bitrate to a quality floor. A video refused for its size, here or by the bridge,
  shows `NusaChatStrings.videoTooLarge`, which suggests a shorter video. Bubbles show `NusaChatVideoContent`; a tap
  opens `NusaChatVideoViewerPage`. Turn it off with `NusaChatAttachmentOptions(video: false)`. Needs a bridge that
  accepts `video/mp4` uploads and `video` messages.
* `ChatMessageType.video`, `ChatMedia.thumbnailPath`, `ChatAttachment.thumbnailPath`, `NusaChatTrimRange`,
  `NusaChatVideoSpec`, `NusaChatVideoInfo`, `NusaChatMediaError.compressionFailed`.
* `MediaTooLargeFailure` for an upload the bridge refuses for its size.
* The attachment menu's "Galeri" is now "Foto", since it only picks photos. `NusaChatStrings.attachGallery` keeps its
  name.

**Breaking / visible changes**

* `ChatMessageType` has a new value, so an exhaustive `switch` on it in a host app must handle `video`.
* `NusaChatAttachmentKind` and `NusaChatMediaError` have new values (`video`, `compressionFailed`).
* `NusaChatTheme`'s constructor has a new required parameter, `videoIconColor`.
* `NusaChatMediaService` has new methods (`pickVideo`, `videoInfo`, `videoThumbnails`, `compressVideo`,
  `cancelVideoCompression`, `discardVideo`, `downloadVideo`) that a custom implementation must add.
* Android apps need `minSdk` 24. nusa_chat now has native Android code (`NusaChatPlugin`) that uses Media3 1.9.2.

## 0.5.2

* `NusaChatConfig.clientVersion`: the host app's version, sent as `client_version` when the session starts. The
  bridge hands the chat to the Naila assistant only from the website's `min_client_version`
  (e.g. `2.0.0`). Values that are not dotted digits are not sent.

## 0.5.1

* Web support. The chat, history, photos (gallery and in-app camera), photo crop and drawing, documents, voice
  notes and location work in the browser. Picked and edited files are kept as blob URLs and uploaded from memory.
* On the web the browser sends the page's own `Origin` on the REST calls and the WebSocket upgrade, so
  `NusaChatConfig.origin` is not sent there. The host page's origin must be in the website's `allowed_origins`,
  and the bridge must allow it for CORS.
* Voice notes on the web are Opus in WebM (`audio/webm`; Chrome, Firefox) or AAC in MP4 (`audio/mp4`; Safari).
* The in-app camera no longer closes when the camera has no zoom, torch or focus point (most webcams).

## 0.5.0

* `NusaChatClient.getConversations()`: a page of the visitor's conversations, including closed ones
  (`ChatConversationPage`, `ChatConversation`).
* `NusaChatClient.getVisitorMessages()`: the visitor's messages across all conversations, newest first.
  `ChatMessage.conversationId` tells which conversation each belongs to.
* `NusaChatClient.getConversationMessages()`: the messages of one conversation, open or closed.
* Reply buttons: agent `interactive` messages show their buttons under the bubble (`NusaChatMessageButtons`). A tap
  sends a `button_reply` and shows its title as the visitor's message; the buttons then stay disabled. Needs a
  bridge with `interactive` support (migration `0008_interactive_message_type`).
* `ChatMessageType.interactive`, `ChatButton`, `ChatMessage.buttons`, `ChatMessage.buttonReply`. Custom rows get
  `NusaChatMessageData.onButtonTap`.

**Breaking / visible changes**

* `NusaChatTheme`'s constructor has new required parameters (`messageButtonColor`, `messageButtonTextStyle`,
  `messageButtonDisabledOpacity`). Themes made from `NusaChatTheme.fallback().copyWith(...)` are unaffected.
* `ChatMessageType` has a new value, so an exhaustive `switch` on it in a host app must handle `interactive`.

## 0.4.0

* `NusaChatPage.initialMessages`: what the chat opens with, as `NusaChatInitialMessage`s — a text, images
  (local files), or both; each image is its own bubble and the text is the first image's caption.
* `NusaChatPage.autoSendInitialMessages`: sends them in order once the chat has loaded. Without it the texts
  prefill the composer and the images open in the pre-send preview.
* `NusaChatPage.initialMessage` is deprecated; use `initialMessages: [NusaChatInitialMessage(text: ...)]`.

## 0.3.0

* `NusaChatConfig.fcmToken`: sent as `fcm_token` with every session start. The bridge does not store it yet —
  push needs the backend to read this field.
* `NusaChatClient(config).getActiveSession()`: the visitor's open conversation (`ChatSession`) for the host
  app's own views, without opening the chat screen. Uses `POST .../sessions`, so a new conversation is opened
  when none is.

## 0.2.0

* `NusaChatPage.initialMessage`: prefills the composer; the visitor edits and sends it.
* Long-press a message to copy its text (or a media caption). Custom bubbles get it as `NusaChatMessageData.onLongPress`.
* Snackbar styling in `NusaChatTheme` (`snackBarColor`, `snackBarTextStyle`, `snackBarBehavior`, `snackBarRadius`, `snackBarDuration`, `snackBarMargin`), used by every notice in the chat, camera and photo editor. `showNusaChatSnackBar` shows one from custom UI.

**Breaking / visible changes**

* Snackbars no longer follow the host app's `SnackBarTheme`; they use the new `NusaChatTheme` snackbar fields
  (dark, floating, rounded by default).
* `NusaChatTheme`'s constructor has new required snackbar parameters. Themes made from
  `NusaChatTheme.fallback().copyWith(...)` are unaffected.

## 0.1.0

* Text chat over NusaContact Socket Bridge (session, history, WebSocket with Origin, HTTP fallback, reconnect + resync).
* Photos (gallery and in-app camera) with crop, rotate and drawing (pencil, text, arrow); documents, location and voice notes.
* Emoji panel with categories, search and recently used emoji.
* Day dividers, floating date while scrolling, full-screen photo viewer with pinch and double-tap zoom.
* Theme, strings and builders to restyle or replace every part of the screen.
