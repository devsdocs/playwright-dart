import 'dart:io';

import 'package:playwright_dart/playwright_dart.dart';

Future<void> main() async {
  final endpoint = Platform.environment['BROWSER_CDP_URL'];
  if (endpoint == null || endpoint.isEmpty) {
    stderr.writeln('Set BROWSER_CDP_URL to your browser endpoint.');
    exitCode = 1;
    return;
  }

  try {
    final playwright = await PlaywrightDart.create(
      autoClose: false,
      logLevel: LogLevel.none,
    );
    try {
      final browser = await playwright.chromium.connectOverCDP(
        endpointURL: endpoint,
        timeout: 15000,
      );
      try {
        if (browser.contexts.isEmpty || browser.contexts.first.pages.isEmpty) {
          stderr.writeln('Open a tab in the hosted Chromium browser first.');
          exitCode = 1;
          return;
        }
        final page = browser.contexts.first.pages.first;
        print(await page.title());
      } finally {
        await browser.close();
      }
    } finally {
      await playwright.stop();
    }
  } catch (_) {
    // Driver errors can include the endpoint. Keep it out of terminal output.
    stderr.writeln(
      'Could not read the tab. Check the browser and its CDP link.',
    );
    exitCode = 1;
  }
}
