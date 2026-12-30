# nusa_chat

In-app customer chat ("NusaChat") for Flutter apps on **Android, iOS and the web**, connected to a NusaContact Socket
Bridge over REST and WebSocket.

## Features

- Real-time text chat with history, optimistic sending, retry, HTTP fallback and automatic reconnect.
- Videos from the gallery: trimmed to 1 minute 30 seconds and compressed on the device to under 15 MB before sending. A video that already fits is sent as it is on Android.
- Photos from the gallery or an in-app camera, with crop (free, 1:1, 4:5, 16:9, rotate) and drawing
  (pencil, text, arrow) before sending.
- Documents (PDF, Word, Excel), current location and voice notes.
- Emoji panel with categories, search (Indonesian and English) and recently used emoji.
- Links in messages open with a tap.
- Reply to a message with a quote: swipe it to the right or long-press it; on the web, use the arrow in its corner.
- Long-press a message to copy its text; on the web, select the text instead.
- Day dividers and a floating date while scrolling; full-screen photo viewer with pinch and double-tap zoom.
- Restyle with `NusaChatTheme` / `NusaChatStrings`, or replace parts with builders.

## Usage

```dart
NusaChat.open(
  context,
  page: NusaChatPage(
    config: const NusaChatConfig(
      baseUrl: 'https://chat-nusa.example.com',
      websiteId: 'web_1',
      origin: 'https://app.example.com',  // must be in the website's allowed_origins
      visitorId: '6281234567890',         // optional: your customer id / normalised phone
      displayName: 'Budi Santoso',        // optional: contact name for the agent
    ),
    onReportTap: () {},                   // shows the top-right report button
  ),
);
```

Without `visitorId` the server generates one and the plugin remembers it on the device, so the same visitor
resumes the same conversation.

### Push notifications (FCM)

The plugin does not depend on Firebase. Pass the device token and it is sent as `fcm_token` with every session
start (the bridge has to store it to push agent replies):

```dart
NusaChatConfig(..., fcmToken: await FirebaseMessaging.instance.getToken())
```

### Naila assistant (`client_version`)

The bridge hands a chat to the Naila assistant only when the session is opened with a `client_version` at least
the `min_client_version` configured for the website (e.g. `2.0.0`). Naila answers
with a "Hubungi Helpdesk" button; tapping it passes the chat to an agent. Without a version, or with a lower one,
the visitor gets the old flow: a greeting, then an agent.

```dart
NusaChatConfig(..., clientVersion: (await PackageInfo.fromPlatform()).version) // e.g. "2.1.0"
```

Only dotted digits are sent (`2`, `2.1.0`, up to four parts, at most 20 characters); a build suffix such as
`2.1.0+15` or `2.1.0-beta` is dropped rather than sent, since the bridge would refuse the session.

### Slash commands

When the visitor types `/`, the chat lists the website's commands from the bridge (`GET .../commands`) above the
composer, narrowed down as they type; tapping one puts it in the composer (e.g. `/status `) for the visitor to send.
When the request fails or returns no commands, nothing is shown. Turn it off with `NusaChatPage(..., commands: false)`.

### Enter to send

Enter on a physical keyboard sends (a computer, or a keyboard on a phone or tablet); Shift+Enter makes a new line.
The phone's on-screen keyboard makes new lines. With `NusaChatPage(..., enterSends: true)` every Enter sends, the
on-screen one too: in the apps the keyboard shows a Send key instead of the new-line key.

Restyle it through the theme (every field is optional; null follows the composer):

```dart
NusaChatPage(
  config: config,
  theme: NusaChatTheme.fallback().copyWith(
    commandColor: Colors.white,
    commandBorderColor: Colors.grey.shade300,
    commandTextStyle: const TextStyle(fontWeight: FontWeight.w700, color: Colors.indigo),
    commandDescriptionStyle: TextStyle(fontSize: 12, color: Colors.grey.shade600),
    commandMaxHeight: 200, // scrolls past this, with a scrollbar and a fade at the bottom
  ),
)
```

or replace it entirely:

```dart
NusaChatPage(
  config: config,
  commandSuggestionsBuilder: (context, commands, onSelected) => MyCommandList(commands, onTap: onSelected),
)
```

### Replies

Swiping a message to the right, or "Balas" in its long-press menu, puts it above the composer; the next text, file or
location sent quotes it. On the web an arrow in the corner of the message under the mouse opens the same menu, and the
swipe also works with two fingers on a trackpad (not in Firefox) or by dragging with the mouse; dragging over the text
itself selects it. The visitor can reply to the agent's messages and their own, once the server has saved them. Tapping
a quote scrolls to its message when that is loaded; a message from an older conversation is only shown in the quote.

The message is sent with `context_message_id`, and quotes come back as `reply_to`. A bridge that does not know them yet
sends the message without its quote; turn replying off for it with `NusaChatPage(..., replies: false)`.

### Active session in your own views

```dart
final client = NusaChatClient(config);
final session = await client.getActiveSession(); // ChatSession: visitorId, conversationId
await client.dispose();
```

This is the same `POST /v1/widget/{website_id}/sessions` the chat screen makes, so when no conversation is open
(e.g. closed after 24h idle) the server opens a new one. Failures throw `NusaChatException` (`message`,
`statusCode`).

### Conversation history in your own views

```dart
final client = NusaChatClient(config);
final page = await client.getConversations(page: 1, limit: 20); // open and closed, latest activity first
final thread = await client.getConversationMessages(page.conversations.first.id); // oldest first
final messages = await client.getVisitorMessages(limit: 50);    // all conversations, newest first
await client.dispose();
```

Neither opens a conversation. The visitor is `NusaChatConfig.visitorId`, or the id remembered from an earlier chat;
without either the result is empty. An id the server does not know throws `NusaChatException` with status 404.
`page.hasMore` tells whether to fetch the next page; `ChatMessage.conversationId` groups messages by conversation.
The example app's "Riwayat percakapan" screen (`example/lib/history_page.dart`) shows them in use.

### Opening with a message

```dart
NusaChatPage(
  config: config,
  initialMessages: [
    NusaChatInitialMessage(text: 'Saya mau tanya produk ini', imagePaths: [front.path, back.path]),
    NusaChatInitialMessage(text: 'Ada warna lain?'),
  ],
  autoSendInitialMessages: true,
)
```

Each `NusaChatInitialMessage` is a text, images, or both. Each image is its own bubble and the text is the first
image's caption, so the example sends three bubbles: front photo with the caption, back photo, then the text.
`imagePaths` are local files — download product photos first.

With `autoSendInitialMessages` they are sent in order once the chat has loaded. Without it the texts prefill the
composer and the images open in the pre-send preview with their captions, for the visitor to send. Images the
bridge would reject (type, size) are skipped with a notice: the caption moves to the next image, or is sent (or
prefilled) on its own when none is left.

### Embed in a website (iframe)

Any website, Flutter or not, can show the chat in an `<iframe>`. The package has no ready-made embed page: build a small
web app around `NusaChatPage`, starting from the example's
[`embed.dart`](example/lib/embed.dart) and [`embed_options.dart`](example/lib/embed_options.dart).

**1. Build and host the chat.** Copy both files into the `lib/` of a Flutter web app that depends on `nusa_chat` and
`web`, then build and host `build/web`, e.g. at `https://chat-widget.example.com`:

```sh
flutter build web -t lib/embed.dart \
  --dart-define=NUSA_CHAT_BASE_URL=https://chat-nusa.example.com \
  --dart-define=NUSA_CHAT_WEBSITE_IDS=web_1,web_2   # ids allowed in ?website=, the first is the default
```

**2. Add the iframe** to the website. Without `allow` the browser refuses the camera, microphone and location:

```html
<iframe src="https://chat-widget.example.com/?website=web_1&amp;color=7f3bba&amp;title=Bantuan&amp;close=0"
  title="Chat" allow="camera; microphone; geolocation; clipboard-write"
  style="width:390px;height:680px;border:0;border-radius:18px"></iframe>
```

**3. URL parameters**, all optional; invalid values are ignored:

| Parameter | Changes |
|---|---|
| `website` | Website id on the bridge. Only ids in `NUSA_CHAT_WEBSITE_IDS`; without it, or with any other, the first one |
| `color` | Visitor bubbles, send button and input border, as `rrggbb` |
| `appbar` | App bar background, as `rrggbb` |
| `title` | App bar title |
| `agent` | Agent name |
| `hint` | Composer placeholder |
| `close=0` | Hides the X, for an iframe without the script below |
| `enter=1` | Enter on a phone's on-screen keyboard sends too, as with [`enterSends: true`](#enter-to-send). Enter on a computer always sends |

Anyone can edit the URL, so never read `visitorId` or `baseUrl` from it. For any other styling, change `embed.dart`
(see [Customization](#customization)); the website's CSS only reaches the box around the chat.

**4. Floating button (optional).** Tapping X sends `nusa_chat:close` to the website, which hides the iframe:

```html
<button id="chat-button" type="button">Chat</button>
<script>
  const chatUrl = new URL('https://chat-widget.example.com/?color=7f3bba');
  let frame;

  document.getElementById('chat-button').addEventListener('click', () => {
    if (!frame) { // loaded on the first click, so it does not slow the page down
      frame = document.createElement('iframe');
      frame.title = 'Chat';
      frame.allow = 'camera; microphone; geolocation; clipboard-write';
      frame.style.cssText = 'position:fixed;right:24px;bottom:24px;width:390px;max-width:calc(100% - 48px);' +
        'height:min(680px, 100vh - 48px);border:0;border-radius:18px;z-index:10';
      frame.src = chatUrl.href;
      document.body.append(frame);
    }
    frame.style.visibility = 'visible';
  });

  window.addEventListener('message', (event) => {
    if (event.origin !== chatUrl.origin || event.source !== frame?.contentWindow) return;
    if (event.data === 'nusa_chat:close') frame.style.visibility = 'hidden'; // not display: none
  });
</script>
```

[`landing.html`](example/web/landing.html) is a complete page, with a panel, animation and mobile layout.

**5. Server setup and limits**

- Add the iframe's origin (`https://chat-widget.example.com`, not the website's) to `allowed_origins` of every website
  id used, and let the bridge answer its CORS preflight.
- The bridge cannot tell which site embeds the chat. Limit it with a header on the chat host:
  `Content-Security-Policy: frame-ancestors https://www.example.com`.
- Serve both over `https://`, best on the same parent domain (`chat-widget.example.com` in `www.example.com`): on
  another domain the browser may block or clear the iframe's storage, and a returning visitor starts a new conversation.
- Videos cannot be sent from the web; videos from the agent play.

### Platform setup

Each attachment needs its permission in the host app; turn off what you don't use with
`attachments: NusaChatAttachmentOptions(...)` (or `NusaChatAttachmentOptions.none()` for text only).

**Android** (`AndroidManifest.xml`):

```xml
<uses-permission android:name="android.permission.INTERNET"/>
<uses-permission android:name="android.permission.CAMERA"/>                 <!-- camera -->
<uses-permission android:name="android.permission.RECORD_AUDIO"/>           <!-- voice notes -->
<uses-permission android:name="android.permission.ACCESS_COARSE_LOCATION"/> <!-- location -->
<uses-permission android:name="android.permission.ACCESS_FINE_LOCATION"/>
```

Photos and videos use the system photo picker, so no storage permission is needed.

Android needs `minSdk` 24 for video compression.

**iOS** (`Info.plist`): `NSCameraUsageDescription`, `NSMicrophoneUsageDescription`,
`NSLocationWhenInUseUsageDescription`, and `NSPhotoLibraryUsageDescription` (iOS 13 only).

**Web**: the camera, microphone and location prompts come from the browser, which allows them only on
`https://` (or `localhost`).

### Server requirement

`origin` must be registered in `allowed_origins` of the `websites` row for `websiteId` — otherwise the
session call returns `403` and the socket is closed with `1008`.

Videos also need the bridge to accept `video/mp4` uploads up to 16 MB and `video` messages. Until it does, turn them off
with `NusaChatAttachmentOptions(video: false)`; otherwise the upload fails and the bubble offers a retry.

On the **web** the browser sends the page's own origin and `origin` is not used, so the origin of the page that
hosts the app (e.g. `https://app.example.com`) must be in `allowed_origins` instead, and the bridge must answer
its CORS preflight for the REST calls.

## Customization

| What | How |
|---|---|
| Colours / text styles | `theme: NusaChatTheme.fallback().copyWith(myBubbleColor: …, sendButtonGradient: …)` |
| Texts | `strings: NusaChatStrings(title: 'Bantuan', agentName: 'CS Nusanet', hintText: …)` — `agentName` is shown when the bridge gives no `sender_name`, and for automatic replies |
| App bar actions | `actions: [NusaChatIconButton(icon: Icon(Icons.call), onTap: …)]` |
| Back button | `leading:` (replace) or `onBack:` (behaviour) |
| Whole app bar | `appBarBuilder: (context, data) => AppBar(...)` — `data` has title, connection, onBack |
| Message row | `messageBuilder: (context, data, defaultWidget) => …` |
| Bubble only | `bubbleBuilder: (context, data) => …` (wire `data.onLongPress` to keep reply and copy, or show a `NusaChatMessageMenu` on the web, show the text with `NusaChatMessageText` and `data.onLinkTap` to keep links, and `data.message.replyTo` with `NusaChatQuote` and `data.onQuoteTap` to keep quotes) |
| Quote look | `theme: NusaChatTheme.fallback().copyWith(myQuoteColor: …, myQuoteNameStyle: …, myQuoteTextStyle: …, agentQuoteColor: …, agentQuoteNameStyle: …, agentQuoteTextStyle: …, quotedHighlightColor: …)` — the `agentQuote*` ones also style the bar above the composer |
| Link look | `theme: NusaChatTheme.fallback().copyWith(myLinkStyle: …, agentLinkStyle: …)` |
| Agent avatar | `agentAvatarBuilder: (context) => NusaChatAvatar(child: Image.asset(...))` |
| Composer | `inputBarBuilder: (context, composer) => …` (`controller`, `focusNode`, `send`, `canSend`) |
| Send button | `sendButtonBuilder: (context, onSend) => …` (`onSend` is null when empty) |
| Loading / error / empty / connection banner | `loadingBuilder`, `errorBuilder`, `emptyBuilder`, `connectionBuilder` |
| Snackbar look | `theme: NusaChatTheme.fallback().copyWith(snackBarColor: …, snackBarTextStyle: …, snackBarBehavior: …, snackBarRadius: …, snackBarDuration: …, snackBarMargin: …)` |
| Notices (e.g. rate limited, "Pesan disalin") | `onNotice: (context, message) => …` replaces the snackbar entirely |

Every default widget (`NusaChatAppBar`, `NusaChatBubble`, `NusaChatMessageRow`, `NusaChatAvatar`,
`NusaChatInputBar`, `NusaChatSendButton`, `NusaChatIconButton`, `NusaChatQuote`) is exported, so custom builders can reuse them.
They read colours from `NusaChatThemeScope.of(context)`.

## Behaviour

- Bootstrap `POST /v1/widget/{website_id}/sessions` → history `GET …/messages` → WebSocket `/v1/ws` with an explicit
  `Origin` header (on the web, the browser's).
- Sent messages appear immediately (clock icon) and turn to a double check once the server saves them (`ack`). Acks carry no client
  id, so they are matched to pending messages in send order.
- `rate_limited` / errors mark the message failed — tap to resend.
- When the socket is down, text goes over the HTTP fallback.
- Disconnects reconnect with backoff (1s → 30s) and resync history with `?since=`. Close code `1008`
  (conversation closed after 24h idle) bootstraps a new conversation once.
- The socket is closed while the app is in the background and reopened on resume.

## Architecture

Clean architecture:

```
lib/src/
  config/            NusaChatConfig
  core/              error (Failure), use_cases (UseCase/StreamUseCase), theme, util/styles (colours, spacing, type)
  features/data/     data_sources (remote Dio, socket, local prefs), models (json_serializable), repositories
  features/domain/   entities, repositories (contract), use_cases
  features/presentation/  bloc/chat, pages/nusa_chat_page.dart, widgets
  injection_container.dart   own GetIt instance (never GetIt.instance)
```

## Development

```sh
flutter pub get
dart run build_runner build
flutter analyze && flutter test
```

### Example app + mock bridge

```sh
cd example
dart run tool/mock_bridge.dart                      # fake bridge on :4000, seeded with a sample conversation
flutter run                                         # emulator/simulator → 10.0.2.2 / 127.0.0.1
flutter run --dart-define=NUSA_CHAT_BASE_URL=http://<mac-lan-ip>:4000   # real device
curl -X POST localhost:4000/agent/<visitor_id> -d '{"text":"Halo dari agent"}'   # push an agent reply
```

Against a real bridge: `--dart-define=NUSA_CHAT_BASE_URL=… --dart-define=NUSA_CHAT_WEBSITE_ID=… --dart-define=NUSA_CHAT_ORIGIN=…`.

### Embedded in an HTML page

A plain HTML landing page with a chat button (see [Embed in a website](#embed-in-a-website-iframe)):

```sh
cd example
dart run tool/mock_bridge.dart                      # in another terminal; allows http://localhost:5173
flutter build web -t lib/embed.dart
python3 -m http.server 5173 -d build/web            # open http://localhost:5173/landing.html
```

## License

MIT — see [LICENSE](LICENSE). Bundled fonts, icons and emoji data keep their own licenses; see
[THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md).
