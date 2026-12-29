// ignore_for_file: use_function_type_syntax_for_parameters, inference_failure_on_function_return_type, inference_failure_on_untyped_parameter
import 'package:freezed_annotation/freezed_annotation.dart';

part 'function_typed_parameter.freezed.dart';

@freezed
abstract class FunctionTyped with _$FunctionTyped {
  factory FunctionTyped({required int color(), required int size}) =
      _FunctionTyped;
}

@freezed
abstract class FunctionTypedReturn with _$FunctionTypedReturn {
  factory FunctionTypedReturn({required void nothing(), required untyped()}) =
      _FunctionTypedReturn;
}

@freezed
abstract class FunctionTypedParameters with _$FunctionTypedParameters {
  factory FunctionTypedParameters(
    int positional(String a, [int? b]), {
    required int named(String a, {required int b, int? c}),
    required int nested(int inner(String a)),
    required int untyped(a),
  }) = _FunctionTypedParameters;
}

@freezed
abstract class FunctionTypedNullable with _$FunctionTypedNullable {
  factory FunctionTypedNullable(
    int? requiredPositional()?, [
    int optionalPositional()?,
  ]) = _FunctionTypedNullable;

  factory FunctionTypedNullable.named({
    required int? requiredPositional()?,
    int optionalPositional()?,
  }) = _FunctionTypedNullableNamed;
}

@freezed
abstract class FunctionTypedGeneric<S> with _$FunctionTypedGeneric<S> {
  factory FunctionTypedGeneric({
    required T method<T extends Object>(T value),
    required S fromClass(S value),
  }) = _FunctionTypedGeneric<S>;
}

@unfreezed
abstract class FunctionTypedMutable with _$FunctionTypedMutable {
  factory FunctionTypedMutable({required int color()}) = _FunctionTypedMutable;
}

@freezed
sealed class FunctionTypedUnion with _$FunctionTypedUnion {
  factory FunctionTypedUnion.a({
    required int same(String value),
    required T generic<T>(T value),
    required int covariant(),
    required int mixedSyntax(),
    required int functionOrValue(),
  }) = FunctionTypedUnionA;

  factory FunctionTypedUnion.b({
    required int same(String value),
    required T generic<T>(T value),
    required num covariant(),
    required int Function() mixedSyntax,
    required int functionOrValue,
  }) = FunctionTypedUnionB;
}

int defaultCallback() => 1;

@freezed
abstract class FunctionTypedDefault with _$FunctionTypedDefault {
  factory FunctionTypedDefault({@Default(defaultCallback) int callback()}) =
      _FunctionTypedDefault;
}

@freezed
class FunctionTypedPrimary({
  required final T generic<T>(T value),
  final int optional()?,
}) with _$FunctionTypedPrimary {}

// `$FunctionTypedCopyWith` does not exist yet when the generator runs.
@freezed
abstract class FunctionTypedGenerated with _$FunctionTypedGenerated {
  factory FunctionTypedGenerated({
    required $FunctionTypedCopyWith<FunctionTyped> callback(
      $FunctionTypedCopyWith<FunctionTyped> value,
    ),
  }) = _FunctionTypedGenerated;
}

@freezed
sealed class FunctionTypedGeneratedUnion with _$FunctionTypedGeneratedUnion {
  // Not a union case, so the type of its parameter is irrelevant.
  factory FunctionTypedGeneratedUnion.from({
    required $FunctionTypedMutableCopyWith<FunctionTypedMutable> callback(),
  }) => throw UnimplementedError('$callback');

  factory FunctionTypedGeneratedUnion.a({
    required $FunctionTypedCopyWith<FunctionTyped> callback(),
    required $FunctionTypedCopyWith<FunctionTyped> maybe(),
  }) = FunctionTypedGeneratedUnionA;

  factory FunctionTypedGeneratedUnion.b({
    required $FunctionTypedCopyWith<FunctionTyped> callback(),
    $FunctionTypedCopyWith<FunctionTyped> maybe()?,
  }) = FunctionTypedGeneratedUnionB;
}

@freezed
sealed class FunctionTypedGenericUnion with _$FunctionTypedGenericUnion {
  factory FunctionTypedGenericUnion.a({
    required T renamed<T>(T a),
    required T maybe<T>(T value),
  }) = FunctionTypedGenericUnionA;

  factory FunctionTypedGenericUnion.b({
    required T renamed<T>(T b),
    T maybe<T>(T value)?,
  }) = FunctionTypedGenericUnionB;
}
