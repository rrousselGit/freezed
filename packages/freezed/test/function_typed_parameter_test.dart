// The local variable types check the static types of the generated getters.
// ignore_for_file: omit_local_variable_types
import 'package:test/test.dart';

import 'integration/function_typed_parameter.dart';

int one() => 1;
int two() => 2;
int length(String value) => value.length;
T identity<T>(T value) => value;
T identityObject<T extends Object>(T value) => value;

void main() {
  test('exposes the function type, copyWith, == and toString', () {
    final value = FunctionTyped(color: one, size: 1);

    final int Function() color = value.color;
    expect(color(), 1);

    expect(value.copyWith(color: two), FunctionTyped(color: two, size: 1));
    expect(value.copyWith(size: 2), FunctionTyped(color: one, size: 2));
    expect(value, FunctionTyped(color: one, size: 1));
    expect(value.hashCode, FunctionTyped(color: one, size: 1).hashCode);
    expect(value, isNot(FunctionTyped(color: two, size: 1)));
    expect('$value', 'FunctionTyped(color: $one, size: 1)');
  });

  test('supports void and omitted return types', () {
    void nothing() {}
    final value = FunctionTypedReturn(nothing: nothing, untyped: one);

    final void Function() readNothing = value.nothing;
    expect(readNothing, nothing);
    final dynamic Function() readUntyped = value.untyped;
    expect(readUntyped(), 1);
    expect(value.copyWith(untyped: two).untyped(), 2);
  });

  test('keeps the parameters of the function', () {
    final value = FunctionTypedParameters(
      (a, [b]) => b ?? a.length,
      named: (a, {required b, c}) => a.length + b + (c ?? 0),
      nested: (inner) => inner('abc'),
      untyped: (a) => a.hashCode,
    );

    final int Function(String a, [int? b]) positional = value.positional;
    expect(positional('ab'), 2);
    expect(positional('ab', 5), 5);
    final int Function(String a, {required int b, int? c}) named = value.named;
    expect(named('ab', b: 1), 3);
    expect(named('ab', b: 1, c: 1), 4);
    final int Function(int Function(String a) inner) nested = value.nested;
    expect(nested(length), 3);
    final int Function(dynamic a) untyped = value.untyped;
    expect(untyped(1), 1.hashCode);
    expect(value.copyWith(nested: (inner) => 42).nested(length), 42);
  });

  test('supports nullable functions, required and optional', () {
    final value = FunctionTypedNullable(null);

    final int? Function()? requiredPositional = value.requiredPositional;
    expect(requiredPositional, isNull);
    final int Function()? optionalPositional = value.optionalPositional;
    expect(optionalPositional, isNull);

    final filled = value.copyWith(
      requiredPositional: one,
      optionalPositional: two,
    );
    expect(filled, FunctionTypedNullable(one, two));
    expect(filled.copyWith(requiredPositional: null).requiredPositional, null);
    expect(
      FunctionTypedNullable.named(requiredPositional: one).optionalPositional,
      isNull,
    );
  });

  test('supports generic functions and generic classes', () {
    final value = FunctionTypedGeneric<int>(
      method: identityObject,
      fromClass: (value) => value + 1,
    );

    final T Function<T extends Object>(T value) method = value.method;
    expect(method<String>('a'), 'a');
    final int Function(int value) fromClass = value.fromClass;
    expect(fromClass(1), 2);
    expect(value.copyWith(fromClass: (value) => 0).fromClass(1), 0);
  });

  test('supports default values', () {
    final int Function() callback = FunctionTypedDefault().callback;
    expect(callback, defaultCallback);
    expect(FunctionTypedDefault(callback: two).callback(), 2);
  });

  test('supports primary constructors', () {
    final value = FunctionTypedPrimary(generic: identity);

    final T Function<T>(T value) generic = value.generic;
    expect(generic<String>('a'), 'a');
    expect(value.optional, isNull);
    expect(value.copyWith(optional: one).optional!(), 1);
  });

  test('exposes a setter with the function type on @unfreezed classes', () {
    final value = FunctionTypedMutable(color: one)..color = two;

    expect(value.color(), 2);
  });

  test('exposes functions shared by all union cases', () {
    final FunctionTypedUnion a = FunctionTypedUnion.a(
      same: length,
      generic: identity,
      covariant: one,
      mixedSyntax: one,
      functionOrValue: one,
    );
    final FunctionTypedUnion b = FunctionTypedUnion.b(
      same: length,
      generic: identity,
      covariant: () => 1.5,
      mixedSyntax: one,
      functionOrValue: 1,
    );

    for (final value in [a, b]) {
      final int Function(String value) same = value.same;
      expect(same('abc'), 3);
      final T Function<T>(T value) generic = value.generic;
      expect(generic<String>('a'), 'a');
      final int Function() mixedSyntax = value.mixedSyntax;
      expect(mixedSyntax(), 1);
      expect(value.copyWith(mixedSyntax: two).mixedSyntax(), 2);
      expect(value.copyWith(same: (_) => 0).same('abc'), 0);
    }
    final num Function() covariant = b.covariant;
    expect(covariant(), 1.5);
    final Object functionOrValue = b.functionOrValue;
    expect(functionOrValue, 1);
    expect(a.functionOrValue, one);
  });

  test('supports types that are not generated yet', () {
    $FunctionTypedCopyWith<FunctionTyped> callback() =>
        FunctionTyped(color: one, size: 1).copyWith;

    final value = FunctionTypedGenerated(callback: (value) => value);
    final $FunctionTypedCopyWith<FunctionTyped> Function(
      $FunctionTypedCopyWith<FunctionTyped> value,
    )
    read = value.callback;
    expect(read(callback())(size: 2).size, 2);

    final union = FunctionTypedGeneratedUnion.b(callback: callback);
    final $FunctionTypedCopyWith<FunctionTyped> Function() readUnion =
        union.callback;
    expect(readUnion()(size: 3).size, 3);
    final $FunctionTypedCopyWith<FunctionTyped> Function()? maybe = union.maybe;
    expect(maybe, isNull);
    expect(union.copyWith(maybe: callback).maybe, callback);
  });

  test('supports generic functions that differ between union cases', () {
    final a = FunctionTypedGenericUnion.a(renamed: identity, maybe: identity);
    final b = FunctionTypedGenericUnion.b(renamed: identity);

    for (final value in [a, b]) {
      final T Function<T>(T value) renamed = value.renamed;
      expect(renamed<int>(1), 1);
      final copy = value.copyWith(renamed: identity, maybe: identity);
      final T Function<T>(T value)? maybe = copy.maybe;
      expect(maybe!<int>(1), 1);
    }
    expect(b.maybe, isNull);
  });
}
