# Playwright Dart

[![pub package](https://img.shields.io/pub/v/playwright_dart.svg)](https://pub.dev/packages/playwright_dart)
[![License: MIT](https://img.shields.io/badge/license-MIT-blue.svg)](https://opensource.org/licenses/MIT)
[![codecov](https://codecov.io/gh/devsdocs/playwright-dart/branch/main/graph/badge.svg)](https://codecov.io/gh/devsdocs/playwright-dart)
[![AI Assisted](https://img.shields.io/badge/AI-Assisted-purple.svg)](https://github.com/devsdocs/playwright-dart)

A Dart port of [Playwright](https://playwright.dev) — browser automation for Chromium, Firefox, and WebKit.

This is an actively developed port that covers the core Playwright surface area used in most real-world automation and testing workflows. It targets Playwright protocol v1.64.1 and keeps up with the upstream API as development continues.

## Features

- 🚀 **Launch & control** Chromium, Firefox, and WebKit
- 🎯 **Locator API** with `getByRole`, `getByText`, `getByLabel`, and more — accepting both strings and `RegExp`
- ✅ **Locator assertions** — 15+ assertions including `toBeVisible`, `toHaveText`, `toBeEditable`, `toHaveCSS`, and more
- 🛡️ **Type-safe API** — generic `evaluate<T>()`, `Response.json<T>()`, and auto-JSON serialization
- 🌐 **Network interception** — abort, mock, and modify requests
- 🔐 **WebAuthn support** — virtual authenticators and credential management
- 📸 **Screenshots & PDFs** — capture pages in any format
- 🔍 **Tracing** — record and view traces in the Playwright Trace Viewer
- 📊 **HTML Reporter** — comprehensive test reporting with asset copying support
- ⚙️ **Configuration** — YAML and JSON configuration file support
- ⚡ **Auto-downloads** Playwright driver and browser binaries
- 📦 **No Node.js required** — Node is bundled automatically!
- 🐧 **Linux-ready** — Automatically handles OS-level browser dependencies during setup

## 📦 Seamless Experience (No Node.js Required!)

You **do not** need to install Node.js to use this package!

To guarantee compatibility across operating systems without forcing users to manage Node versions, `playwright_dart` automatically downloads a pre-compiled Playwright Driver directly from Microsoft's CDN. This driver **bundles its own isolated, perfectly compatible version of Node.js** (`node.exe` / `node`).

This means your users and CI pipelines can run browser automation seamlessly out-of-the-box using only Dart. No `npm install`, no global node requirements!

### 🐧 Linux System Dependencies

While Node.js is not required, Playwright still requires certain system-level dependencies to run browsers on Linux. If these dependencies are missing, you may encounter an error similar to this:

```text
╔══════════════════════════════════════════════════════╗
║ Host system is missing dependencies to run browsers. ║
║ Please install them with the following command:      ║
║                                                      ║
║     sudo npx playwright install-deps                 ║
║                                                      ║
║ Alternatively, use apt:                              ║
║     sudo apt-get install libatk1.0-0t64\             ║
║         libxcomposite1\                              ║
║         libxdamage1\                                 ║
║         libxfixes3\                                  ║
║         libxrandr2\                                  ║
║         libgbm1\                                     ║
║         libasound2t64\                               ║
║         libatspi2.0-0t64                             ║
║                                                      ║
║ <3 Playwright Team                                   ║
╚══════════════════════════════════════════════════════╝
```

To resolve this, you can install the required dependencies using the suggested command:
```bash
sudo npx playwright install-deps
```
Or by manually installing the packages via `apt-get` as indicated in the error message.

## Installation

```yaml
dependencies:
  playwright_dart: ^3.14.1
```

## Quick Start

```dart
import 'package:playwright_dart/playwright_dart.dart';

void main() async {
  final playwright = await PlaywrightDart.create();
  final browser = await playwright.chromium.launch();
  final page = await browser.newPage();

  await page.goto('https://playwright.dev');
  await page.getByRole('link', name: 'Get started').click();
  await page.screenshot(path: 'screenshot.png');

  await browser.close();
}
```

## Remote Browser Connection (Skip Browser Download)

For Playwright servers launched with `launchServer()`, use `BrowserType.connect()` to connect
directly without local setup or browser installation:

```dart
import 'package:playwright_dart/playwright_dart.dart';

void main() async {
  final playwright = await PlaywrightDart.create();
  final browser = await playwright.chromium.connect(
    'ws://127.0.0.1:3000/ws',
  );
  final context = await browser.newContext();
  final page = await context.newPage();
  print(await page.title());
  await browser.close();
}
```

### Attach to hosted Chromium over CDP

For a hosted Chromium instance, pass the provider's browser-level `wss://` CDP
URL to `connectOverCDP()`. Copy the complete URL from the provider. It can carry
a credential in its path or query string. See [Cloudbrowser's CDP connection
guide](https://cloudbrowser.tv/docs/connections) for one example of how a provider
issues and revokes these URLs.

Load the URL into `BROWSER_CDP_URL` from your secret store and open a tab in the
hosted browser. Run [`example/hosted_cdp.dart`](example/hosted_cdp.dart) to read
the first existing tab. The example sets `LogLevel.none` to keep the endpoint
out of Playwright Dart logs and reports connection errors without printing the
URL. Keep it out of application logs and shared CI output as well.

CDP is available for Chromium. The example closes its client connection at the
end. Follow the provider's lifecycle controls when you need to stop the remote
browser.

## Locators

Playwright's [Locator API](https://playwright.dev/docs/locators) is well supported, including string and `RegExp` matching:

```dart
// By role
await page.getByRole('button', name: 'Submit').click();

// By text (string or RegExp)
await page.getByText('Welcome').isVisible();
await page.getByText(RegExp(r'welcom', caseSensitive: false)).isVisible();

// By label
await page.getByLabel('Email').fill('user@example.com');

// By test ID
await page.getByTestId('nav-menu').click();

// Chaining
await page.locator('nav').getByText('Docs').click();

// State assertions
final isVisible = await page.locator('.modal').isVisible();
final text = await page.locator('h1').textContent();
```

## Type-Safe Evaluation

Playwright Dart supports fully type-safe JavaScript evaluation with smart casting. JavaScript numbers (`double` in Dart) are automatically cast to `int` when requested:

```dart
// Returns a typed int! No runtime casting errors.
final count = await page.evaluate<int>('() => document.querySelectorAll("a").length');

// Works for all JS primitives and objects
final title = await page.evaluate<String>('() => document.title');
final isReady = await page.evaluate<bool>('() => document.readyState === "complete"');
final data = await page.evaluate<Map<String, dynamic>>('() => ({ user: "alice", id: 1 })');
```

> **Tip:** You can view a fully runnable example demonstrating all type-safe features (including evaluation and network interception) at [`example/type_safe_api.dart`](example/type_safe_api.dart).

## API Testing & Requests

You can use the `APIRequestContext` to make raw HTTP requests with automatic JSON serialization and type-safe response parsing:

```dart
final request = await playwright.newRequest();

// The `data` parameter automatically serializes Maps and Lists to JSON!
final response = await request.post(
  'https://api.example.com/users',
  data: {'name': 'Alice', 'role': 'admin'},
);

// Type-safe JSON response parsing
final json = await response.json<Map<String, dynamic>>();
print(json['id']); 

await request.dispose();
```

## Network Interception

Intercept, mock, or abort network requests:

```dart
// Block all images
await page.route('**/*.{png,jpg,jpeg}', (route) async {
  await route.abort();
});

// Mock an API response
await page.route('**/api/users', (route) async {
  await route.fulfill(
    status: 200,
    headers: {'content-type': 'application/json'},
    body: '{"users": [{"name": "Alice"}]}',
  );
});

// Wait for a specific network request using a type-safe generic predicate
final requestFuture = page.waitForRequest(
  RouteMatcher.function<Request>((req) => req.url.contains('/api/data') && req.method == 'POST')
);

// Trigger the request
await page.getByRole(AriaRole.button).click();
final request = await requestFuture;
print('Captured POST request to: ${request.url}');
```

## Tracing

Record traces for debugging with the [Playwright Trace Viewer](https://playwright.dev/docs/trace-viewer):

```dart
await browser.startTracing(page: page, screenshots: true);
await page.goto('https://example.com');
final trace = await browser.stopTracing();
// Save trace bytes to a .zip file and open with: npx playwright show-trace trace.zip
```

## CDP Session

Access the Chrome DevTools Protocol directly:

```dart
final session = await context.newCDPSession(page);
await session.send('Network.enable');
await session.send('Performance.enable');
```

## HTML Reporter

Generate comprehensive HTML test reports with asset copying support:

```dart
import 'package:playwright_dart/playwright_dart.dart';

void main() async {
  final reporter = HtmlReporter(
    outputDir: 'test-results/html-report',
    metadata: ReportMetadata(
      title: 'My Test Suite',
      projectName: 'My Project',
      startTime: DateTime.now(),
    ),
  );

  reporter.addTestResult(TestResult(
    name: 'User can login',
    file: 'test/auth_test.dart',
    status: TestStatus.passed,
    duration: 2340,
    steps: [
      TestStep(title: 'Navigate to login', duration: 450, status: 'passed'),
      TestStep(title: 'Enter credentials', duration: 890, status: 'passed'),
    ],
    screenshotPath: 'test-results/screenshots/login.png',
  ));

  await reporter.generate();
  // Opens test-results/html-report/index.html
}
```

## Configuration

Configure Playwright using YAML or JSON files:

**playwright.config.yaml**
```yaml
launchOptions:
  headless: true
  channel: chrome
contextOptions:
  viewport:
    width: 1280
    height: 720
test:
  testDir: "test"
timeout:
  defaultTimeout: 30000
outputDir: "test-results"
workers: 4
```

```dart
import 'package:playwright_dart/playwright_dart.dart';

void main() async {
  // Load from file
  final config = await PlaywrightConfig.load();
  
  // Or parse directly
  final config = PlaywrightConfig.fromYaml(yamlString);
  final config = PlaywrightConfig.fromJson(jsonString);
}
```

## API Coverage

| Category | Classes |
|----------|---------|
| **Core** | `Playwright`, `Browser`, `BrowserType`, `BrowserContext`, `Page`, `Frame` |
| **Interaction** | `Locator`, `ElementHandle`, `JSHandle`, `Keyboard`, `Mouse` |
| **Network** | `Request`, `Response`, `Route`, `APIRequestContext`, `WebSocket`, `WebSocketRoute` |
| **Utilities** | `Tracing`, `CDPSession`, `Dialog`, `Worker`, `Artifact`, `Waiter` |
| **Errors** | `PlaywrightError`, `TimeoutError`, `TargetClosedError` |
| **Debugging** | `Debugger`, `DebugController`, `BindingCall`, `EventTarget` |
| **Platform** | `Android`, `AndroidDevice`, `Electron`, `ElectronApplication` |

**35 wrapper classes** • **326 channel methods**

## Contributing

```bash
# Regenerate protocol bindings from Playwright source
dart tool/generate_protocol.dart

# Verify API
dart tool/find_missing.dart

# Run tests
dart test --concurrency=1

# Static analysis
dart analyze
```

## License

MIT — see [LICENSE](LICENSE) for details.

**Note on Licensing**: This project is a Dart port of the Playwright API and uses the MIT license. The original Playwright project is licensed under Apache 2.0. This port implements the Playwright protocol using original Dart code and is compatible with both licenses. The MIT license was chosen for this port to provide maximum flexibility to Dart developers while maintaining proper attribution to the original Playwright project.

---

> 🤖 **AI-Assisted Development**
>
> This repository was built and maintained with the assistance of an advanced AI agent. The AI helped port the entire Playwright Node.js API to Dart, generated the protocol bindings, and test coverage for the protocol structures!

## 💝 Support This Project

This project is developed with the help of AI tools, which incur ongoing costs to maintain and improve the library. While I'm grateful to be able to share this work with the community, the financial burden of AI-assisted development adds up over time.

If you've found `playwright_dart` useful in your projects — whether for testing, automation, or browser control — and you'd like to support its continued development, I would deeply appreciate your contribution. Your support helps cover AI costs and allows me to dedicate more time to features, bug fixes, and keeping the library up-to-date with Playwright's releases.

Of course, there's no obligation whatsoever. This project will always remain free and open-source. But if you feel inclined to give back, any amount — no matter how small — makes a meaningful difference and is received with sincere gratitude.

**[❤️ Sponsor on GitHub](https://github.com/sponsors/devsdocs)**
