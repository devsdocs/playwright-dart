import '../interaction/jshandle.dart';
import '../generated/channels.dart';
import '../infrastructure/serialization.dart';

/// Interface for ElectronApplication
abstract interface class ElectronApplication {
  Stream<ConsoleMessage> get onConsole;
  Stream<ElectronApplication> get onClose;

  /// Returns the BrowserWindow object that corresponds to the given Playwright page.
  ///
  /// **Usage**
  ///
  /// ```dart
  /// await electronApplication.browserWindow(page);
  /// ```
  ///
  /// **Arguments**
  /// - `page` PageBase
  ///
  ///   Page to retrieve the window for.
  ///
  /// **Returns**
  /// - Future&lt;[JSHandle]&gt;
  Future<ElectronApplicationBrowserWindowResult> browserWindow(PageBase page);
  Future<T> evaluateExpression<T>(
    String expression, {
    bool? isFunction,
    Object? arg,
  });
  Future<JSHandle> evaluateExpressionHandle(
    String expression, {
    bool? isFunction,
    Object? arg,
  });
  Future<void> updateSubscription(
    ElectronApplicationUpdateSubscriptionEvent event,
    bool enabled,
  );
}

class ElectronApplicationImpl extends ElectronApplicationBase
    implements ElectronApplication {
  @override
  Stream<ConsoleMessage> get onConsole {
    return onEvent
        .where((e) => e['event'] == 'console')
        .map((e) {
          final params = e['params'] as Map<String, dynamic>;
          final mixin = params[r'$mixin'];
          return ConsoleMessage.fromJson(
            mixin is Map<String, dynamic> ? mixin : params,
            connection: connection,
          );
        });
  }

  @override
  Stream<ElectronApplication> get onClose {
    return onEvent.where((e) => e['event'] == 'close').map((e) => this);
  }

  ElectronApplicationImpl(
    super.connection,
    super.channelType,
    super.guid,
    super.initializer, [
    super.parent,
  ]);

  @override
  Future<ElectronApplicationBrowserWindowResult> browserWindow(
    PageBase page,
  ) async {
    return await channel.browserWindow(page: page);
  }

  @override
  Future<T> evaluateExpression<T>(
    String expression, {
    bool? isFunction,
    Object? arg,
  }) async {
    final result = await channel.evaluateExpression(
      expression: expression,
      isFunction: isFunction,
      arg: serializeArgument(arg),
    );
    return castEvaluateResult<T>(parseSerializedValue(result.value));
  }

  @override
  Future<JSHandle> evaluateExpressionHandle(
    String expression, {
    bool? isFunction,
    Object? arg,
  }) async {
    final result = await channel.evaluateExpressionHandle(
      expression: expression,
      isFunction: isFunction,
      arg: serializeArgument(arg),
    );
    return result.handle as JSHandle;
  }

  @override
  Future<void> updateSubscription(
    ElectronApplicationUpdateSubscriptionEvent event,
    bool enabled,
  ) async {
    await channel.updateSubscription(event: event, enabled: enabled);
  }
}
