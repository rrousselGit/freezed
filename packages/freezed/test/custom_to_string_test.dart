import 'package:build/build.dart';
import 'package:build_test/build_test.dart';
import 'package:freezed/builder.dart';
import 'package:test/test.dart';

Future<TestBuilderResult> _build(Map<String, String> libraries) async {
  final readerWriter = TestReaderWriter(rootPackage: 'freezed');
  await readerWriter.testing.loadIsolateSources();

  return testBuilder(
    freezed(BuilderOptions.empty),
    {
      for (final MapEntry(key: name, value: source) in libraries.entries)
        'freezed|lib/$name.dart':
            '''
import 'package:freezed_annotation/freezed_annotation.dart';
part '$name.freezed.dart';

$source
''',
    },
    readerWriter: readerWriter,
    onLog: (_) {},
  );
}

void main() {
  test('throws if toString is overridden without a MyClass._()', () async {
    const libraries = {
      'Single': r'''
@freezed
abstract class Single with _$Single {
  const factory Single(int value) = _Single;
  @override
  String toString() => 'custom';
}
''',
      'Union': r'''
@freezed
sealed class Union with _$Union {
  const factory Union.a() = A;
  const factory Union.b() = B;
  @override
  String toString() => 'custom';
}
''',
      'PartialWith': r'''
mixin ToStringMixin {
  @override
  String toString() => 'mixin';
}

@freezed
sealed class PartialWith with _$PartialWith {
  @With<ToStringMixin>()
  const factory PartialWith.a() = A;
  const factory PartialWith.b() = B;
  @override
  String toString() => 'custom';
}
''',
      'WithString': r'''
mixin Other<T> {}

@freezed
abstract class WithString<T> with _$WithString<T> {
  @With.fromString('Other<T>')
  const factory WithString(T value) = _WithString<T>;
  @override
  String toString() => 'custom';
}
''',
      'WithStringList': r'''
mixin First<T> {}
mixin Second {}

@freezed
abstract class WithStringList with _$WithStringList {
  @With.fromString('First<int>, Second')
  const factory WithStringList(int value) = _WithStringList;
  @override
  String toString() => 'custom';
}
''',
      'WithStringTypedef': r'''
mixin Other {}
typedef Alias = Other;

@freezed
abstract class WithStringTypedef with _$WithStringTypedef {
  @With.fromString('Alias')
  const factory WithStringTypedef(int value) = _WithStringTypedef;
  @override
  String toString() => 'custom';
}
''',
      'Generic': r'''
@freezed
abstract class Generic<T> with _$Generic<T> {
  const factory Generic(T value) = _Generic<T>;
  @override
  String toString() => 'custom';
}
''',
      'Unfreezed': r'''
@unfreezed
abstract class Unfreezed with _$Unfreezed {
  factory Unfreezed(int value) = _Unfreezed;
  @override
  String toString() => 'custom';
}
''',
      'Disabled': r'''
@Freezed(toStringOverride: false)
abstract class Disabled with _$Disabled {
  const factory Disabled(int value) = _Disabled;
  @override
  String toString() => 'custom';
}
''',
    };

    final result = await _build(libraries);

    expect(
      result.errors,
      unorderedMatches([
        for (final name in libraries.keys)
          allOf(
            contains('The class $name overrides toString'),
            contains('const $name._();'),
          ),
      ]),
    );
  });

  test('allows toString overrides that generated classes respect', () async {
    final result = await _build({
      'valid': r'''
@freezed
abstract class PrivateConstructor with _$PrivateConstructor {
  const PrivateConstructor._();
  const factory PrivateConstructor(int value) = _PrivateConstructor;
  @override
  String toString() => 'custom';
}

@freezed
abstract class const PrivatePrimary._() with _$PrivatePrimary {
  const factory PrivatePrimary(int value) = _PrivatePrimary;
  @override
  String toString() => 'custom';
}

@freezed
sealed class Union with _$Union {
  const Union._();
  const factory Union.a() = A;
  const factory Union.b() = B;
  @override
  String toString() => 'custom';
}

@unfreezed
abstract class Unfreezed with _$Unfreezed {
  const Unfreezed._();
  factory Unfreezed(int value) = _Unfreezed;
  @override
  String toString() => 'custom';
}

@Freezed(toStringOverride: false)
abstract class Disabled with _$Disabled {
  const Disabled._();
  const factory Disabled(int value) = _Disabled;
  @override
  String toString() => 'custom';
}

mixin ToStringMixin {
  @override
  String toString() => 'custom';
}

@freezed
abstract class FromMixin with ToStringMixin, _$FromMixin {
  const FromMixin._();
  const factory FromMixin(int value) = _FromMixin;
}

class Base {
  const Base();
  @override
  String toString() => 'custom';
}

@freezed
abstract class FromSuperclass extends Base with _$FromSuperclass {
  const FromSuperclass._();
  const factory FromSuperclass(int value) = _FromSuperclass;
}

@freezed
class const Primary(final int value) with _$Primary {
  @override
  String toString() => 'custom';
}

@freezed
class Classic with _$Classic {
  const Classic(this.value);
  final int value;
  @override
  String toString() => 'custom';
}
''',
    });

    expect(result.errors, isEmpty);
    expect(result.succeeded, isTrue);
  });

  test('allows toString if a MyClass._() would not change anything', () async {
    final result = await _build({
      'valid': r'''
@freezed
abstract class NotOverridden with _$NotOverridden {
  const factory NotOverridden(int value) = _NotOverridden;
}

@Freezed(toStringOverride: false)
abstract class Disabled with _$Disabled {
  const factory Disabled(int value) = _Disabled;
}

@Freezed(toStringOverride: true)
abstract class Forced with _$Forced {
  const factory Forced(int value) = _Forced;
  @override
  String toString() => 'custom';
}

@freezed
abstract class Abstract with _$Abstract {
  const factory Abstract(int value) = _Abstract;
  @override
  String toString();
}

@freezed
abstract class NotGenerated with _$NotGenerated {
  const factory NotGenerated(int value) = Custom;
  @override
  String toString() => 'custom';
}

class Custom with _$NotGenerated implements NotGenerated {
  const Custom(this.value);
  @override
  final int value;
}

mixin ToStringMixin {
  @override
  String toString() => 'mixin';
}

@freezed
abstract class FromWith with _$FromWith {
  @With<ToStringMixin>()
  const factory FromWith(int value) = _FromWith;
  @override
  String toString() => 'custom';
}

@freezed
abstract class FromWithString with _$FromWithString {
  @With.fromString('ToStringMixin')
  const factory FromWithString(int value) = _FromWithString;
  @override
  String toString() => 'custom';
}

mixin GenericToStringMixin<T> {
  @override
  String toString() => 'mixin';
}

@freezed
abstract class FromGenericWith<T> with _$FromGenericWith<T> {
  @With.fromString('GenericToStringMixin<T>')
  const factory FromGenericWith(T value) = _FromGenericWith<T>;
  @override
  String toString() => 'custom';
}

mixin Other<T> {}

@freezed
abstract class FromWithList with _$FromWithList {
  @With.fromString('Other<List<int>>, ToStringMixin')
  const factory FromWithList(int value) = _FromWithList;
  @override
  String toString() => 'custom';
}

typedef Alias = ToStringMixin;

@freezed
abstract class FromWithTypedef with _$FromWithTypedef {
  @With.fromString('Alias')
  const factory FromWithTypedef(int value) = _FromWithTypedef;
  @override
  String toString() => 'custom';
}

class Interface {
  @override
  String toString() => 'interface';
}

@freezed
abstract class FromInterface with _$FromInterface implements Interface {
  const factory FromInterface(int value) = _FromInterface;
}
''',
    });

    expect(result.errors, isEmpty);
    expect(result.succeeded, isTrue);
  });
}
