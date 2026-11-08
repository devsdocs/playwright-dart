import 'dart:convert';
import '../interaction/interaction_types.dart';
import '../generated/channels.dart';
import 'channel_owner.dart';

dynamic parseSerializedValue(
  SerializedValue value, [
  Map<int, dynamic>? refs,
]) {
  final refMap = refs ?? <int, dynamic>{};
  if (value.ref != null) return refMap[value.ref!];
  if (value.n != null) return value.n;
  if (value.b != null) return value.b;
  if (value.s != null) return value.s;
  if (value.v != null) {
    final v = value.v!.value;
    if (v == 'undefined' || v == 'null') return null;
    if (v == 'NaN') return double.nan;
    if (v == 'Infinity') return double.infinity;
    if (v == '-Infinity') return double.negativeInfinity;
    if (v == '-0') return -0.0;
  }
  if (value.r != null) {
    // Parse regex: {p: pattern, f: flags}
    final pattern = value.r!.p;
    final flags = value.r!.f;
    try {
      return RegExp(
        pattern,
        multiLine: flags.contains('m'),
        caseSensitive: !flags.contains('i'),
        dotAll: flags.contains('s'),
        unicode: flags.contains('u'),
      );
    } catch (_) {
      return pattern; // Fallback to string if regex parsing fails
    }
  }
  if (value.a != null) {
    final result = <dynamic>[];
    if (value.id != null) {
      refMap[value.id!] = result;
    }
    for (final e in value.a!) {
      result.add(parseSerializedValue(e, refMap));
    }
    return result;
  }
  if (value.o != null) {
    final result = <String, dynamic>{};
    if (value.id != null) {
      refMap[value.id!] = result;
    }
    for (final entry in value.o!) {
      result[entry.k] = parseSerializedValue(entry.v, refMap);
    }
    return result;
  }
  return null;
}

/// Casts a deserialized JS value to [T], handling the JS number quirk:
/// JavaScript has no integers — all numbers arrive as [double].
/// When [T] is [int] and the value is a whole number, this converts
/// automatically so callers can write `evaluate<int>(...)` naturally.
T castEvaluateResult<T>(dynamic value) {
  if (value is double && T == int) {
    return value.toInt() as T;
  }
  return value as T;
}

SerializedArgument serializeArgument(dynamic value) {
  final handles = <ChannelOwner>[];
  return SerializedArgument(
    value: serializeValue(value, handles),
    handles: handles,
  );
}

SerializedValue serializeValue(
  dynamic value, [
  List<ChannelOwner>? handles,
  Map<Object, int>? visited,
]) {
  if (value is ChannelOwner) {
    final list = handles ?? <ChannelOwner>[];
    final index = list.length;
    list.add(value);
    return SerializedValue(h: index);
  }
  if (value == null) return SerializedValue(v: V.undefined);
  if (value is int) return SerializedValue(n: value.toDouble());
  if (value is double) {
    if (value.isNaN) return SerializedValue(v: V.nan);
    if (value == double.infinity) {
      return SerializedValue(v: V.infinity);
    }
    if (value == double.negativeInfinity) {
      return SerializedValue(v: V.minusInfinity);
    }
    if (value == 0.0 && value.isNegative) {
      return SerializedValue(v: V.minusZero);
    }
    return SerializedValue(n: value);
  }
  if (value is bool) return SerializedValue(b: value);
  if (value is String) return SerializedValue(s: value);
  if (value is RegExp) {
    // Serialize regex: {p: pattern, f: flags}
    final flags = <String>[];
    if (!value.isCaseSensitive) flags.add('i');
    if (value.isMultiLine) flags.add('m');
    if (value.isDotAll) flags.add('s');
    if (value.isUnicode) flags.add('u');
    return SerializedValue(
      r: SerializedValueR(p: value.pattern, f: flags.join()),
    );
  }
  if (value is List) {
    final seen = visited ?? Map<Object, int>.identity();
    final existingId = seen[value];
    if (existingId != null) {
      return SerializedValue(ref: existingId);
    }
    final id = seen.length + 1;
    seen[value] = id;
    return SerializedValue(
      id: id,
      a: value.map((e) => serializeValue(e, handles, seen)).toList(),
    );
  }
  if (value is Map) {
    final seen = visited ?? Map<Object, int>.identity();
    final existingId = seen[value];
    if (existingId != null) {
      return SerializedValue(ref: existingId);
    }
    final id = seen.length + 1;
    seen[value] = id;
    final objects = value.entries
        .map(
          (e) => SerializedValueOItems(
            k: e.key.toString(),
            v: serializeValue(e.value, handles, seen),
          ),
        )
        .toList();
    return SerializedValue(id: id, o: objects);
  }
  return SerializedValue(v: V.undefined);
}

class SelectOptionParams {
  final List<ElementHandleBase>? elements;
  final List<Map<String, dynamic>>? options;
  SelectOptionParams({this.elements, this.options});
}

SelectOptionParams parseSelectOptions(List<SelectOption>? values) {
  if (values == null) return SelectOptionParams();

  final elements = <ElementHandleBase>[];
  final options = <Map<String, dynamic>>[];

  for (final item in values) {
    if (item.element != null) {
      elements.add(item.element as ElementHandleBase);
    } else if (item.value != null || item.label != null || item.index != null) {
      options.add(item.toJson());
    }
  }

  return SelectOptionParams(
    elements: elements.isNotEmpty ? elements : null,
    options: options.isNotEmpty ? options : null,
  );
}

class InputFilesParams {
  final List<Map<String, dynamic>>? payloads;
  final List<String>? localPaths;
  InputFilesParams({this.payloads, this.localPaths});
}

InputFilesParams parseInputFiles(List<InputFile>? files) {
  if (files == null) return InputFilesParams();

  final payloads = <Map<String, dynamic>>[];
  final localPaths = <String>[];

  for (final item in files) {
    if (item.path != null) {
      localPaths.add(item.path!);
    } else if (item.payload != null) {
      final map = item.payload!.toJson();
      if (map['buffer'] is List<int>) {
        map['buffer'] = base64Encode(map['buffer'] as List<int>);
      }
      payloads.add(map);
    }
  }

  return InputFilesParams(
    payloads: payloads.isNotEmpty ? payloads : null,
    localPaths: localPaths.isNotEmpty ? localPaths : null,
  );
}
