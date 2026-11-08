import 'package:test/test.dart';
import 'package:playwright_dart/src/core/browser_type.dart';
import 'package:playwright_dart/src/core/browser.dart';
import 'package:playwright_dart/src/core/browser_context.dart';
import 'package:playwright_dart/src/core/frame.dart';
import 'package:playwright_dart/src/core/page.dart';
import 'package:playwright_dart/src/infrastructure/serialization.dart';
import 'package:playwright_dart/src/interaction/element_handle.dart';
import 'package:playwright_dart/src/interaction/jshandle.dart';
import 'package:playwright_dart/src/network/request.dart';
import 'package:playwright_dart/src/generated/channels.dart';
import '../infrastructure/mock_transport.dart';

void main() {
  group('API Interfaces (channels.dart wrappers)', () {
    test('BrowserType.launch sends launch command and returns Browser', () async {
      final testConnection = TestConnection(
        handler: (request) {
          if (request['method'] == 'launch') {
            return {
              'id': request['id'],
              'result': {
                'browser': {'guid': 'Browser_1'},
              },
            };
          }
          return {};
        },
      );

      // Inject BrowserType
      testConnection.dispatchCreate('BrowserType', 'BrowserType_1', {
        'executablePath': '/bin/chrome',
        'name': 'chromium',
      });
      final browserType =
          testConnection.getObject('BrowserType_1') as BrowserTypeImpl;

      // Inject Browser response object ahead of time so the channel owner is ready
      testConnection.dispatchCreate('Browser', 'Browser_1', {
        'version': '123.0',
      });

      final browser = await browserType.launch(
        options: LaunchOptions(headless: false, timeout: 0),
      );
      expect(browser, isNotNull);
      expect(browser.version, '123.0');

      final launchReq = testConnection.transport.sentMessages.firstWhere(
        (m) => m['method'] == 'launch',
      );
      expect(launchReq['params']['headless'], false);
    });

    test(
      'Browser.newContext sends newContext command and returns BrowserContext',
      () async {
        final testConnection = TestConnection(
          handler: (request) {
            if (request['method'] == 'newContext') {
              return {
                'id': request['id'],
                'result': {
                  'context': {'guid': 'BrowserContext_1'},
                },
              };
            }
            return {};
          },
        );

        testConnection.dispatchCreate('BrowserType', 'BrowserType_chromium', {
          'executablePath': '',
          'name': 'chromium',
        });
        testConnection.dispatchCreate('BrowserType', 'BrowserType_firefox', {
          'executablePath': '',
          'name': 'firefox',
        });
        testConnection.dispatchCreate('BrowserType', 'BrowserType_webkit', {
          'executablePath': '',
          'name': 'webkit',
        });
        testConnection.dispatchCreate('LocalUtils', 'Utils_1', {});
        testConnection.dispatchCreate('Android', 'Android_1', {});
        testConnection.dispatchCreate('Electron', 'Electron_1', {});
        testConnection.dispatchCreate('Playwright', 'Playwright_1', {
          'chromium': {'guid': 'BrowserType_chromium'},
          'firefox': {'guid': 'BrowserType_firefox'},
          'webkit': {'guid': 'BrowserType_webkit'},
          'utils': {'guid': 'Utils_1'},
          'android': {'guid': 'Android_1'},
          'electron': {'guid': 'Electron_1'},
        });

        testConnection.dispatchCreate('Browser', 'Browser_1', {
          'version': '123.0',
        });
        final browser = testConnection.getObject('Browser_1') as BrowserImpl;

        testConnection.dispatchCreate('Tracing', 'Tracing_1', {});
        testConnection.dispatchCreate('APIRequestContext', 'RequestContext_1', {
          'tracing': {'guid': 'Tracing_1'},
        });

        testConnection.dispatchCreate('BrowserContext', 'BrowserContext_1', {
          'isChromium': true,
          'tracing': {'guid': 'Tracing_1'},
          'requestContext': {'guid': 'RequestContext_1'},
        });

        final context = await browser.newContext(
          options: ContextOptions(
            viewport: ContextOptionsViewport(width: 800, height: 600),
          ),
        );
        expect(context, isNotNull);

        final req = testConnection.transport.sentMessages.firstWhere(
          (m) => m['method'] == 'newContext',
        );
        expect(req['params']['viewport']['width'], 800);
        expect(req['params']['viewport']['height'], 600);
      },
    );

    test(
      'BrowserContext.newPage sends newPage command and returns Page',
      () async {
        final testConnection = TestConnection(
          handler: (request) {
            if (request['method'] == 'newPage') {
              return {
                'id': request['id'],
                'result': {
                  'page': {'guid': 'Page_1'},
                },
              };
            }
            return {};
          },
        );

        testConnection.dispatchCreate('Tracing', 'Tracing_1', {});
        testConnection.dispatchCreate('APIRequestContext', 'RequestContext_1', {
          'tracing': {'guid': 'Tracing_1'},
        });
        testConnection.dispatchCreate('BrowserContext', 'BrowserContext_1', {
          'isChromium': true,
          'tracing': {'guid': 'Tracing_1'},
          'requestContext': {'guid': 'RequestContext_1'},
        });
        final context =
            testConnection.getObject('BrowserContext_1') as BrowserContextImpl;

        testConnection.dispatchCreate('Frame', 'Frame_1', {
          'url': 'about:blank',
          'name': '',
          'parentFrame': null,
        });
        testConnection.dispatchCreate('Page', 'Page_1', {
          'mainFrame': {'guid': 'Frame_1'},
          'isClosed': false,
        });

        final page = await context.newPage();
        expect(page, isNotNull);

        final req = testConnection.transport.sentMessages.firstWhere(
          (m) => m['method'] == 'newPage',
        );
        expect(req['guid'], 'BrowserContext_1');
      },
    );

    test('Page.goto sends goto command with URL', () async {
      final testConnection = TestConnection(
        handler: (request) {
          if (request['method'] == 'goto') {
            return {
              'id': request['id'],
              'result': {
                'response': {'guid': 'Response_1'},
              },
            };
          }
          return {};
        },
      );

      testConnection.dispatchCreate('Frame', 'Frame_1', {
        'url': 'about:blank',
        'name': '',
        'parentFrame': null,
      });
      testConnection.dispatchCreate('Page', 'Page_1', {
        'mainFrame': {'guid': 'Frame_1'},
        'isClosed': false,
      });
      final page = testConnection.getObject('Page_1') as PageImpl;

      testConnection.dispatchCreate('Request', 'Request_1', {
        'url': 'https://example.com',
        'method': 'GET',
        'headers': [],
        'postData': null,
        'isNavigationRequest': true,
        'resourceType': 'document',
      });

      testConnection.dispatchCreate('Response', 'Response_1', {
        'url': 'https://example.com',
        'status': 200,
        'statusText': 'OK',
        'headers': [],
        'request': {'guid': 'Request_1'},
        'fromServiceWorker': false,
        'timing': {
          'startTime': 0,
          'domainLookupStart': -1,
          'domainLookupEnd': -1,
          'connectStart': -1,
          'secureConnectionStart': -1,
          'connectEnd': -1,
          'requestStart': -1,
          'responseStart': -1,
          'responseEnd': -1,
        },
      });

      await page.goto('https://example.com', timeout: 5000);

      final req = testConnection.transport.sentMessages.firstWhere(
        (m) => m['method'] == 'goto',
      );
      expect(req['params']['url'], 'https://example.com');
      expect(req['params']['timeout'], 5000);
    });

    test('Request.response and Request.allHeaders deserialize properly', () async {
      final testConnection = TestConnection(
        handler: (request) {
          if (request['method'] == 'response') {
            return {
              'id': request['id'],
              'result': {
                'response': {'guid': 'Response_1'},
              },
            };
          }
          if (request['method'] == 'rawRequestHeaders') {
            return {
              'id': request['id'],
              'result': {
                'headers': [
                  {'name': 'X-Custom-Header', 'value': 'abc'},
                ],
              },
            };
          }
          return {'id': request['id'], 'result': {}};
        },
      );

      testConnection.dispatchCreate('Frame', 'Frame_1', {
        'url': 'https://example.com',
        'name': '',
        'parentFrame': null,
      });
      testConnection.dispatchCreate('Request', 'Request_1', {
        'frame': {'guid': 'Frame_1'},
        'url': 'https://example.com',
        'method': 'GET',
        'headers': <Map<String, dynamic>>[],
        'isNavigationRequest': true,
        'resourceType': 'document',
        'hasPostData': false,
      });
      testConnection.dispatchCreate('Response', 'Response_1', {
        'url': 'https://example.com',
        'status': 200,
        'statusText': 'OK',
        'headers': <Map<String, dynamic>>[],
        'request': {'guid': 'Request_1'},
        'fromServiceWorker': false,
        'timing': {
          'startTime': 0.0,
          'domainLookupStart': -1.0,
          'domainLookupEnd': -1.0,
          'connectStart': -1.0,
          'secureConnectionStart': -1.0,
          'connectEnd': -1.0,
          'requestStart': -1.0,
          'responseStart': -1.0,
          'responseEnd': -1.0,
        },
      });

      final request = testConnection.getObject('Request_1') as RequestImpl;
      final resp = await request.response();
      expect(resp, isNotNull);
      expect(resp!.status, 200);

      final headers = await request.allHeaders();
      expect(headers['x-custom-header'], 'abc');
    });

    test('ElementHandle and Frame handle/textContent methods deserialize properly', () async {
      final testConnection = TestConnection(
        handler: (request) {
          switch (request['method']) {
            case 'getProperty':
            case 'evaluateExpressionHandle':
              return {
                'id': request['id'],
                'result': {
                  'handle': {'guid': 'JSHandle_1'},
                },
              };
            case 'getPropertyList':
              return {
                'id': request['id'],
                'result': {
                  'properties': [
                    {
                      'name': 'propA',
                      'value': {'guid': 'JSHandle_1'},
                    },
                  ],
                },
              };
            case 'frameElement':
              return {
                'id': request['id'],
                'result': {
                  'element': {'guid': 'ElementHandle_1'},
                },
              };
            case 'textContent':
              return {
                'id': request['id'],
                'result': {'value': null},
              };
            default:
              return {'id': request['id'], 'result': {}};
          }
        },
      );

      testConnection.dispatchCreate('Frame', 'Frame_1', {
        'url': 'about:blank',
        'name': '',
        'parentFrame': null,
      });
      testConnection.dispatchCreate('Page', 'Page_1', {
        'mainFrame': {'guid': 'Frame_1'},
        'isClosed': false,
      });
      testConnection.dispatchCreate('JSHandle', 'JSHandle_1', {
        'preview': 'JSHandle@val',
      });
      testConnection.dispatchCreate('ElementHandle', 'ElementHandle_1', {
        'preview': 'ElementHandle@node',
      });

      final frame = testConnection.getObject('Frame_1') as FrameImpl;
      final element =
          testConnection.getObject('ElementHandle_1') as ElementHandleImpl;
      final jsHandle = testConnection.getObject('JSHandle_1') as JSHandleImpl;

      expect(await element.getProperty('propA'), same(jsHandle));
      final props = await element.getProperties();
      expect(props['propA'], same(jsHandle));
      expect(await element.textContent(), equals(''));

      expect(
        await frame.evaluateExpressionHandle('() => 1', arg: jsHandle),
        same(jsHandle),
      );
      expect(await frame.frameElement(), same(element));
      expect(await frame.textContent(selector: '#missing'), equals(''));

      final serialized = serializeArgument([jsHandle]);
      expect(serialized.handles, contains(jsHandle));
      expect(serialized.value.a!.first.h, equals(0));
    });

    test('Locator.description preserves description when chained', () {
      final testConnection = TestConnection(
        handler: (req) => {'id': req['id'], 'result': {}},
      );
      testConnection.dispatchCreate('Frame', 'Frame_1', {
        'url': 'about:blank',
        'name': '',
        'parentFrame': null,
      });
      testConnection.dispatchCreate('Page', 'Page_1', {
        'mainFrame': {'guid': 'Frame_1'},
        'isClosed': false,
      });
      final page = testConnection.getObject('Page_1') as PageImpl;
      final loc = page.locator('button').describe('Submit Btn').first();
      expect(loc.description(), equals('Submit Btn'));
    });

    test('Browser and BrowserContext event streams resolve wire GUID maps', () async {
      final testConnection = TestConnection(
        handler: (req) => {'id': req['id'], 'result': {}},
      );
      testConnection.dispatchCreate('Browser', 'Browser_1', {'version': '1.0'});
      testConnection.dispatchCreate('Tracing', 'Tracing_1', {});
      testConnection.dispatchCreate('APIRequestContext', 'RequestContext_1', {
        'tracing': {'guid': 'Tracing_1'},
      });
      testConnection.dispatchCreate('BrowserContext', 'BrowserContext_1', {
        'isChromium': true,
        'tracing': {'guid': 'Tracing_1'},
        'requestContext': {'guid': 'RequestContext_1'},
      });
      testConnection.dispatchCreate('Frame', 'Frame_1', {
        'url': 'about:blank',
        'name': '',
        'parentFrame': null,
      });
      testConnection.dispatchCreate('Page', 'Page_1', {
        'mainFrame': {'guid': 'Frame_1'},
        'isClosed': false,
      });

      final browser = testConnection.getObject('Browser_1') as BrowserImpl;
      final context =
          testConnection.getObject('BrowserContext_1') as BrowserContextImpl;
      final page = testConnection.getObject('Page_1') as PageImpl;

      final contextFuture = browser.onContext.first;
      testConnection.dispatchEvent('Browser_1', 'context', {
        'context': {'guid': 'BrowserContext_1'},
      });
      expect(await contextFuture, same(context));

      final pageFuture = context.onPage.first;
      testConnection.dispatchEvent('BrowserContext_1', 'page', {
        'page': {'guid': 'Page_1'},
      });
      expect(await pageFuture, same(page));
    });
  });
}
