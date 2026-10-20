import 'package:test/test.dart';
import 'package:playwright_dart/playwright_dart.dart';
import '../infrastructure/mock_transport.dart';

void main() {
  group('Latest Protocol v1.63.0 Features', () {
    late TestConnection testConnection;

    setUp(() {
      testConnection = TestConnection(
        handler: (request) {
          if (request['method'] == 'ariaSnapshotJSON') {
            return {
              'id': request['id'],
              'result': {
                'snapshot': {'role': 'heading', 'name': 'Title', 'level': 1},
              },
            };
          }
          return {'id': request['id'], 'result': <String, dynamic>{}};
        },
      );
    });

    test(
      'Frame.ariaSnapshotJSON sends ariaSnapshotJSON command with options',
      () async {
        testConnection.dispatchCreate('Frame', 'Frame_1', {
          'url': 'https://example.com',
          'name': 'main',
          'parentFrame': null,
        });

        final frame = testConnection.getObject('Frame_1') as FrameImpl;

        final result = await frame.ariaSnapshotJSON(
          selector: 'h1',
          mode: SnapshotMode.ai,
          depth: 3,
          boxes: true,
          timeout: 5000,
        );

        expect(result.snapshot, isNotNull);
        final req = testConnection.transport.sentMessages.firstWhere(
          (m) => m['method'] == 'ariaSnapshotJSON',
        );
        expect(req['guid'], 'Frame_1');
        expect(req['params']['selector'], 'h1');
        expect(req['params']['mode'], 'ai');
        expect(req['params']['depth'], 3);
        expect(req['params']['boxes'], isTrue);
        expect(req['params']['timeout'], 5000);
      },
    );

    test('Page.ariaSnapshotJSON delegates to mainFrame', () async {
      testConnection.dispatchCreate('Frame', 'Frame_1', {
        'url': 'https://example.com',
        'name': 'main',
        'parentFrame': null,
      });
      testConnection.dispatchCreate('Page', 'Page_1', {
        'mainFrame': {'guid': 'Frame_1'},
        'isClosed': false,
      });

      final page = testConnection.getObject('Page_1') as PageImpl;
      final result = await page.ariaSnapshotJSON(
        mode: SnapshotMode.defaultValue,
      );

      expect(result.snapshot, isNotNull);
      final req = testConnection.transport.sentMessages.firstWhere(
        (m) => m['method'] == 'ariaSnapshotJSON',
      );
      expect(req['guid'], 'Frame_1');
      expect(req['params']['mode'], 'default');
    });

    test('Locator.ariaSnapshotJSON passes locator selector to frame', () async {
      testConnection.dispatchCreate('Frame', 'Frame_1', {
        'url': 'https://example.com',
        'name': 'main',
        'parentFrame': null,
      });
      testConnection.dispatchCreate('Page', 'Page_1', {
        'mainFrame': {'guid': 'Frame_1'},
        'isClosed': false,
      });

      final page = testConnection.getObject('Page_1') as PageImpl;
      final locator = page.locator('button.submit');
      final result = await locator.ariaSnapshotJSON(depth: 2);

      expect(result.snapshot, isNotNull);
      final req = testConnection.transport.sentMessages.firstWhere(
        (m) => m['method'] == 'ariaSnapshotJSON',
      );
      expect(req['guid'], 'Frame_1');
      expect(req['params']['selector'], 'button.submit');
      expect(req['params']['depth'], 2);
    });

    test('Page.screencastFrameAck sends frameId to channel', () async {
      testConnection.dispatchCreate('Frame', 'Frame_1', {
        'url': 'https://example.com',
        'name': 'main',
        'parentFrame': null,
      });
      testConnection.dispatchCreate('Page', 'Page_1', {
        'mainFrame': {'guid': 'Frame_1'},
        'isClosed': false,
      });

      final page = testConnection.getObject('Page_1') as PageImpl;
      await page.screencastFrameAck(frameId: 101, timeout: 2000);

      final req = testConnection.transport.sentMessages.firstWhere(
        (m) => m['method'] == 'screencastFrameAck',
      );
      expect(req['guid'], 'Page_1');
      expect(req['params']['frameId'], 101);
      expect(req['params']['timeout'], 2000);
    });

    test('Debugger.enable sends enable command to channel', () async {
      testConnection.dispatchCreate('Debugger', 'Debugger_1', {});
      final debugger = testConnection.getObject('Debugger_1') as DebuggerImpl;

      await debugger.enable(timeout: 3000);

      final req = testConnection.transport.sentMessages.firstWhere(
        (m) => m['method'] == 'enable',
      );
      expect(req['guid'], 'Debugger_1');
      expect(req['params']['timeout'], 3000);
    });

    test(
      'Tracing.start translates snapshots/screenshots to granular protocol params',
      () async {
        testConnection.dispatchCreate('Tracing', 'Tracing_1', {});
        final tracing = testConnection.getObject('Tracing_1') as TracingImpl;

        await tracing.start(
          name: 'my-trace',
          snapshots: true,
          screenshots: true,
          live: false,
        );

        final req = testConnection.transport.sentMessages.firstWhere(
          (m) => m['method'] == 'tracingStart',
        );
        expect(req['guid'], 'Tracing_1');
        expect(req['params']['name'], 'my-trace');
        expect(req['params']['snapshotDom'], isTrue);
        expect(req['params']['snapshotAria'], isTrue);
        expect(req['params']['snapshotScreen'], isTrue);
        expect(req['params']['screencast'], isTrue);
        expect(req['params']['live'], isFalse);
      },
    );

    test(
      'BrowserContext.setHTTPCredentials wraps credentials into list',
      () async {
        testConnection.dispatchCreate('Browser', 'Browser_1', {
          'name': 'chromium',
          'version': '123.0',
        });
        testConnection.dispatchCreate('Tracing', 'Tracing_1', {});
        testConnection.dispatchCreate(
          'APIRequestContext',
          'APIRequestContext_1',
          {},
        );
        testConnection.dispatchCreate('BrowserContext', 'BrowserContext_1', {
          'isChromium': true,
          'tracing': {'guid': 'Tracing_1'},
          'requestContext': {'guid': 'APIRequestContext_1'},
        }, parentGuid: 'Browser_1');

        final ctx =
            testConnection.getObject('BrowserContext_1') as BrowserContextImpl;

        await ctx.setHTTPCredentials(
          HttpCredentials(username: 'admin', password: 'secretpassword'),
        );

        final req = testConnection.transport.sentMessages.firstWhere(
          (m) => m['method'] == 'setHTTPCredentials',
        );
        expect(req['guid'], 'BrowserContext_1');
        expect(req['params']['httpCredentials'], isA<List>());
        final list = req['params']['httpCredentials'] as List;
        expect(list.length, 1);
        expect(list.first.username, 'admin');
        expect(list.first.password, 'secretpassword');
      },
    );
  });

  group('Latest Protocol v1.64.1 Features', () {
    late TestConnection testConnection;

    setUp(() {
      testConnection = TestConnection(
        handler: (request) {
          switch (request['method']) {
            case 'cookies':
              return {
                'id': request['id'],
                'result': {
                  'cookies': [
                    {
                      'name': 'session',
                      'value': 'abc123',
                      'domain': 'example.com',
                      'path': '/',
                      'expires': -1.0,
                      'httpOnly': true,
                      'secure': true,
                      'sameSite': 'Lax',
                    },
                  ],
                },
              };
            case 'webmcpTools':
              return {
                'id': request['id'],
                'result': {
                  'tools': [
                    {
                      'name': 'search',
                      'description': 'Search the site',
                      'inputSchema': {'type': 'object'},
                      'annotations': {
                        'readOnly': true,
                        'untrustedContent': false,
                        'consequential': false,
                      },
                    },
                  ],
                },
              };
            case 'webmcpCallTool':
              return {
                'id': request['id'],
                'result': {
                  'result': {
                    'o': [
                      {
                        'k': 'status',
                        'v': {'s': 'ok'},
                      },
                    ],
                  },
                },
              };
            case 'content':
              return {
                'id': request['id'],
                'result': {
                  'value':
                      '<html><template shadowrootmode="open"></template></html>',
                },
              };
            case 'resolveSelector':
              return {
                'id': request['id'],
                'result': {
                  'resolvedSelector': 'internal:role=button',
                  'locatorCode': "getByRole('button')",
                },
              };
            case 'asLocatorDescription':
              return {
                'id': request['id'],
                'result': {'description': 'button "Submit"'},
              };
            case 'credentialsCreate':
              return {
                'id': request['id'],
                'result': {
                  'credential': {
                    'id': 'cred-1',
                    'rpId': 'example.com',
                    'userHandle': 'user-1',
                    'privateKey': 'priv',
                    'publicKey': 'pub',
                    'signCount': 5,
                  },
                },
              };
            default:
              return {'id': request['id'], 'result': <String, dynamic>{}};
          }
        },
      );
    });

    test(
      'APIRequestContext cookie management (addCookies, cookies, clearCookies)',
      () async {
        testConnection.dispatchCreate('Tracing', 'Tracing_1', {});
        testConnection.dispatchCreate(
          'APIRequestContext',
          'APIRequestContext_1',
          {
            'tracing': {'guid': 'Tracing_1'},
          },
        );

        final apiRequest =
            testConnection.getObject('APIRequestContext_1')
                as APIRequestContextImpl;

        await apiRequest.addCookies([
          SetNetworkCookie(
            name: 'session',
            value: 'abc123',
            domain: 'example.com',
            path: '/',
          ),
        ]);

        final addReq = testConnection.transport.sentMessages.firstWhere(
          (m) => m['method'] == 'addCookies',
        );
        expect(addReq['guid'], 'APIRequestContext_1');
        expect((addReq['params']['cookies'] as List).length, 1);

        final cookies = await apiRequest.cookies(urls: ['https://example.com']);
        expect(cookies.length, 1);
        expect(cookies.first.name, 'session');
        expect(cookies.first.value, 'abc123');

        await apiRequest.clearCookies(name: 'session', domain: 'example.com');
        final clearReq = testConnection.transport.sentMessages.firstWhere(
          (m) => m['method'] == 'clearCookies',
        );
        expect(clearReq['guid'], 'APIRequestContext_1');
        expect(clearReq['params']['name'], 'session');
        expect(clearReq['params']['domain'], 'example.com');
      },
    );

    test('Frame and Page webmcpTools and webmcpCallTool', () async {
      testConnection.dispatchCreate('Frame', 'Frame_1', {
        'url': 'https://example.com',
        'name': 'main',
        'parentFrame': null,
      });
      testConnection.dispatchCreate('Page', 'Page_1', {
        'mainFrame': {'guid': 'Frame_1'},
        'isClosed': false,
      });

      final page = testConnection.getObject('Page_1') as PageImpl;

      final toolsResult = await page.webmcpTools(timeout: 5000);
      expect(toolsResult.tools.length, 1);
      expect(toolsResult.tools.first.name, 'search');
      expect(toolsResult.tools.first.annotations?.readOnly, isTrue);

      final callResult = await page.webmcpCallTool<Map<String, dynamic>>(
        'search',
        input: {'query': 'playwright'},
        timeout: 5000,
      );
      expect(callResult['status'], 'ok');

      final callReq = testConnection.transport.sentMessages.firstWhere(
        (m) => m['method'] == 'webmcpCallTool',
      );
      expect(callReq['guid'], 'Frame_1');
      expect(callReq['params']['name'], 'search');
    });

    test('Page.content and Frame.content pass includeShadow option', () async {
      testConnection.dispatchCreate('Frame', 'Frame_1', {
        'url': 'https://example.com',
        'name': 'main',
        'parentFrame': null,
      });
      testConnection.dispatchCreate('Page', 'Page_1', {
        'mainFrame': {'guid': 'Frame_1'},
        'isClosed': false,
      });

      final page = testConnection.getObject('Page_1') as PageImpl;
      final html = await page.content(includeShadow: true, timeout: 3000);
      expect(html, contains('shadowrootmode'));

      final req = testConnection.transport.sentMessages.firstWhere(
        (m) => m['method'] == 'content',
      );
      expect(req['guid'], 'Frame_1');
      expect(req['params']['includeShadow'], isTrue);
      expect(req['params']['timeout'], 3000);
    });

    test(
      'Frame.resolveSelector passes sdkLanguage and parses locatorCode',
      () async {
        testConnection.dispatchCreate('Frame', 'Frame_1', {
          'url': 'https://example.com',
          'name': 'main',
          'parentFrame': null,
        });

        final frame = testConnection.getObject('Frame_1') as FrameImpl;
        final res = await frame.resolveSelector(
          'button',
          sdkLanguage: SDKLanguage.javascript,
        );
        expect(res.resolvedSelector, 'internal:role=button');
        expect(res.locatorCode, "getByRole('button')");

        final req = testConnection.transport.sentMessages.firstWhere(
          (m) => m['method'] == 'resolveSelector',
        );
        expect(req['params']['sdkLanguage'], 'javascript');
      },
    );

    test('Page.screencastStart passes fps parameter', () async {
      testConnection.dispatchCreate('Frame', 'Frame_1', {
        'url': 'https://example.com',
        'name': 'main',
        'parentFrame': null,
      });
      testConnection.dispatchCreate('Page', 'Page_1', {
        'mainFrame': {'guid': 'Frame_1'},
        'isClosed': false,
      });

      final page = testConnection.getObject('Page_1') as PageImpl;
      await page.screencastStart(fps: 30, quality: 80, sendFrames: true);

      final req = testConnection.transport.sentMessages.firstWhere(
        (m) => m['method'] == 'screencastStart',
      );
      expect(req['guid'], 'Page_1');
      expect(req['params']['fps'], 30);
      expect(req['params']['quality'], 80);
    });

    test(
      'BrowserContext recorder and virtual credential signCount methods',
      () async {
        testConnection.dispatchCreate('Browser', 'Browser_1', {
          'name': 'chromium',
          'version': '125.0',
        });
        testConnection.dispatchCreate('Tracing', 'Tracing_1', {});
        testConnection.dispatchCreate(
          'APIRequestContext',
          'APIRequestContext_1',
          {},
        );
        testConnection.dispatchCreate('BrowserContext', 'BrowserContext_1', {
          'isChromium': true,
          'tracing': {'guid': 'Tracing_1'},
          'requestContext': {'guid': 'APIRequestContext_1'},
        }, parentGuid: 'Browser_1');

        final ctx =
            testConnection.getObject('BrowserContext_1') as BrowserContextImpl;

        await ctx.showRecorder(
          language: 'javascript',
          mode: ShowRecorderMode.recording,
        );
        await ctx.startRecording(language: 'javascript');
        await ctx.stopRecording();

        expect(
          testConnection.transport.sentMessages.any(
            (m) => m['method'] == 'showRecorder',
          ),
          isTrue,
        );
        expect(
          testConnection.transport.sentMessages.any(
            (m) => m['method'] == 'startRecording',
          ),
          isTrue,
        );
        expect(
          testConnection.transport.sentMessages.any(
            (m) => m['method'] == 'stopRecording',
          ),
          isTrue,
        );

        final credRes = await ctx.addVirtualCredential(
          rpId: 'example.com',
          signCount: 5,
        );
        expect(credRes.credential.signCount, 5);
      },
    );

    test(
      'LocalUtils.asLocatorDescription and Tracing.start coverage',
      () async {
        testConnection.dispatchCreate('LocalUtils', 'LocalUtils_1', {});
        testConnection.dispatchCreate('Tracing', 'Tracing_1', {});

        final lu = testConnection.getObject('LocalUtils_1') as LocalUtilsImpl;
        final desc = await lu.asLocatorDescription(
          'button',
          SDKLanguage.javascript,
        );
        expect(desc, 'button "Submit"');

        final tracing = testConnection.getObject('Tracing_1') as TracingImpl;
        await tracing.start(name: 'cov-trace', coverage: true);
        final req = testConnection.transport.sentMessages.firstWhere(
          (m) => m['method'] == 'tracingStart',
        );
        expect(req['params']['coverage'], isTrue);
      },
    );
  });
}
