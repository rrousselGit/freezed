import 'package:build/build.dart';
import 'package:build_test/build_test.dart';
import 'package:freezed/builder.dart';
import 'package:test/test.dart';

import 'common.dart';
import 'integration/class_modifiers.dart';

void main() {
  test('abstract final class extending a final class', () {
    const value = FinalChild(1, b: 'b');

    expect(value, isA<FinalParent>());
    expect(value, const FinalChild(1, b: 'b'));
    expect(value.hashCode, const FinalChild(1, b: 'b').hashCode);
    expect(value, isNot(const FinalChild(2, b: 'b')));
    expect(value.copyWith(b: null), const FinalChild(1));
    expect(value.toString(), 'FinalChild(a: 1, b: b)');
    expect(value.toJson(), {'a': 1, 'b': 'b'});
    expect(FinalChild.fromJson({'a': 1, 'b': 'b'}), value);
  });

  test('final and base classes without a private constructor', () {
    expect(
      const FinalNoPrivateCtor(1).copyWith(a: 2),
      const FinalNoPrivateCtor(2),
    );
    expect(const FinalNoPrivateCtor(1).toString(), 'FinalNoPrivateCtor(a: 1)');

    expect(
      const BaseNoPrivateCtor(1).copyWith(a: 2),
      const BaseNoPrivateCtor(2),
    );
    expect(const BaseNoPrivateCtor(1).toString(), 'BaseNoPrivateCtor(a: 1)');
  });

  test('sealed classes inheriting the restriction', () {
    expect(
      const SealedExtendsFinal(1).copyWith(a: 2),
      const SealedExtendsFinal(2),
    );
    expect(const SealedExtendsFinal(1).toString(), 'SealedExtendsFinal(a: 1)');

    expect(
      const SealedImplementsBase(1).copyWith(a: 2),
      const SealedImplementsBase(2),
    );
    expect(const SealedImplementsBase(1), isA<BaseParent>());

    expect(
      const SealedWithBaseMixin(1).copyWith(a: 2),
      const SealedWithBaseMixin(2),
    );
    expect(const SealedWithBaseMixin(1).mixed, 'mixed');

    expect(const SealedIndirect(1).copyWith(a: 2), const SealedIndirect(2));
    expect(const SealedIndirect(1), isA<FinalParent>());

    expect(
      const SealedInterfaceAndFinal(1).copyWith(a: 2),
      const SealedInterfaceAndFinal(2),
    );
    expect(const SealedInterfaceAndFinal(1), isA<FinalParent>());
  });

  test('generic union', () {
    const value = SealedUnion<String>.second('a', 1);

    expect(value.copyWith(value: 'b'), const SealedUnion.second('b', 1));
    expect(value, isNot(const SealedUnion.first('a')));
    expect(value.toString(), 'SealedUnion<String>.second(value: a, b: 1)');
    expect(switch (value) {
      SealedUnionFirst() => 'first',
      SealedUnionSecond() => 'second',
    }, 'second');
  });

  test('@unfreezed', () {
    final value = BaseUnfreezed(1)..a = 2;

    expect(value.copyWith().a, 2);
    expect(value.toString(), 'BaseUnfreezed(a: 2)');
  });

  test('@With and @Implements', () {
    const mixin = Decorated<int>.mixin(1);
    expect(mixin.copyWith(a: 2), const Decorated<int>.mixin(2));
    expect(mixin, isA<BaseMixin>().having((e) => e.mixed, 'mixed', 'mixed'));

    expect(const Decorated<int>.alias(1), isA<BaseMixin>());
    expect(const DecoratedFromString<int>(1).echo(42), 42);
    expect(const Decorated<int>.aliasFromString(1), isA<BaseMixin>());
    expect(const DecoratedPrefixed<int>(1).prefixed, 'prefixed');
    expect(const Decorated<int>.interface(1), isA<BaseParent>());
  });

  test('only restricts the classes that need it', () async {
    await expectLater(
      compile('''
import 'class_modifiers.dart';

class A implements UnrestrictedInterfaceImpl {
  noSuchMethod(i) => super.noSuchMethod(i);
}
class B extends UnrestrictedSealedImpl {
  B() : super(1);
}
class C<T> extends DecoratedPlain<T> {
  C() : super(1);
}
'''),
      completes,
    );

    await expectLater(
      compile('''
import 'class_modifiers.dart';

final class A<T> extends DecoratedMixin<T> {
  A() : super(1);
}
'''),
      throwsCompileError,
    );
  });

  // Before Dart 3, `final class` is a syntax error, and the modifiers of SDK
  // types are ignored.
  test('libraries older than Dart 3', () async {
    await expectGenerated(r'''
// @dart=2.19
import 'package:freezed_annotation/freezed_annotation.dart';

part 'a.freezed.dart';

@Freezed(
  copyWith: false,
  map: FreezedMapOptions.none,
  when: FreezedWhenOptions.none,
)
abstract class A with _$A {
  @Implements<MapEntry<int, int>>()
  const factory A(int key, int value) = _A;
}
''', contains('\nclass _A implements A, MapEntry<int, int> {'));
  });

  test('sealed types sharing many ancestors', () async {
    await expectGenerated('''
import 'package:freezed_annotation/freezed_annotation.dart';

part 'a.freezed.dart';

sealed class S0 {}
sealed class S1 implements S0 {}
${[for (var i = 2; i <= 100; i++) 'sealed class S$i implements S${i - 1}, S${i - 2} {}'].join('\n')}

@freezed
sealed class A with _\$A implements S100 {
  const factory A(int value) = _A;
}
''', contains('\nclass _A implements A {'));
  });
}

Future<void> expectGenerated(String source, Matcher matcher) async {
  final readerWriter = TestReaderWriter(rootPackage: 'a');
  await readerWriter.testing.loadIsolateSources();

  await testBuilder(
    freezed(BuilderOptions.empty),
    {'a|lib/a.dart': source},
    outputs: {'a|lib/a.freezed.dart': decodedMatches(matcher)},
    readerWriter: readerWriter,
  );
}
