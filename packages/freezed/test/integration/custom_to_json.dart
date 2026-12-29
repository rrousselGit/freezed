import 'package:freezed_annotation/freezed_annotation.dart';

part 'custom_to_json.freezed.dart';
part 'custom_to_json.g.dart';

@freezed
abstract class CustomToJson with _$CustomToJson {
  const CustomToJson._();
  const factory CustomToJson(int a) = _CustomToJson;

  factory CustomToJson.fromJson(Map<String, dynamic> json) =>
      _$CustomToJsonFromJson(json);

  Map<String, dynamic> toJson() => {'custom': a};
}

@freezed
sealed class CustomToJsonUnion with _$CustomToJsonUnion {
  const CustomToJsonUnion._();
  const factory CustomToJsonUnion.first(int a) = CustomToJsonFirst;
  const factory CustomToJsonUnion.second(String b) = CustomToJsonSecond;

  factory CustomToJsonUnion.fromJson(Map<String, dynamic> json) =>
      _$CustomToJsonUnionFromJson(json);

  Map<String, dynamic> toJson() {
    final that = this;
    return switch (that) {
      CustomToJsonFirst() => {
        ..._$CustomToJsonFirstToJson(that),
        'extra': true,
      },
      CustomToJsonSecond() => {'custom': that.b},
    };
  }
}

@Freezed(genericArgumentFactories: true)
abstract class CustomToJsonGeneric<T> with _$CustomToJsonGeneric<T> {
  const CustomToJsonGeneric._();
  const factory CustomToJsonGeneric(T a) = _CustomToJsonGeneric<T>;

  factory CustomToJsonGeneric.fromJson(
    Map<String, dynamic> json,
    T Function(Object?) fromJsonT,
  ) => _$CustomToJsonGenericFromJson(json, fromJsonT);

  Map<String, dynamic> toJson(Object? Function(T) toJsonT) => {
    'custom': toJsonT(a),
  };
}

@Freezed(fromJson: false)
abstract class CustomToJsonWithoutFromJson with _$CustomToJsonWithoutFromJson {
  const CustomToJsonWithoutFromJson._();
  const factory CustomToJsonWithoutFromJson(int a) =
      _CustomToJsonWithoutFromJson;

  factory CustomToJsonWithoutFromJson.fromJson(Map<String, dynamic> json) =>
      CustomToJsonWithoutFromJson(json['b'] as int);

  Map<String, dynamic> toJson() => {
    ..._$CustomToJsonWithoutFromJsonToJson(
      this as _CustomToJsonWithoutFromJson,
    ),
    'extra': true,
  };
}

@Freezed(fromJson: false)
abstract class CustomToJsonPrivate with _$CustomToJsonPrivate {
  const CustomToJsonPrivate._();
  const factory CustomToJsonPrivate(int a) = __CustomToJsonPrivate;

  factory CustomToJsonPrivate.fromJson(Map<String, dynamic> json) =>
      CustomToJsonPrivate(json['b'] as int);

  Map<String, dynamic> toJson() => {
    ..._$CustomToJsonPrivateToJson(this as __CustomToJsonPrivate),
    'extra': true,
  };
}

@Freezed(toJson: true)
abstract class ForcedOverCustomToJson with _$ForcedOverCustomToJson {
  const ForcedOverCustomToJson._();
  const factory ForcedOverCustomToJson(int a) = _ForcedOverCustomToJson;

  factory ForcedOverCustomToJson.fromJson(Map<String, dynamic> json) =>
      _$ForcedOverCustomToJsonFromJson(json);

  @override
  Map<String, dynamic> toJson() => {'custom': a};
}

@freezed
abstract class AbstractToJson with _$AbstractToJson {
  const factory AbstractToJson(int a) = _AbstractToJson;

  factory AbstractToJson.fromJson(Map<String, dynamic> json) =>
      _$AbstractToJsonFromJson(json);

  @override
  Map<String, dynamic> toJson();
}

mixin ToJsonMixin {
  Map<String, dynamic> toJson() => {'mixin': true};
}

@freezed
abstract class ToJsonFromMixin with ToJsonMixin, _$ToJsonFromMixin {
  const ToJsonFromMixin._();
  const factory ToJsonFromMixin(int a) = _ToJsonFromMixin;

  factory ToJsonFromMixin.fromJson(Map<String, dynamic> json) =>
      _$ToJsonFromMixinFromJson(json);
}

abstract class ToJsonBase {
  const ToJsonBase();

  Map<String, dynamic> toJson() => {'base': true};
}

@freezed
abstract class ToJsonFromBase extends ToJsonBase with _$ToJsonFromBase {
  const ToJsonFromBase._();
  const factory ToJsonFromBase(int a) = _ToJsonFromBase;

  factory ToJsonFromBase.fromJson(Map<String, dynamic> json) =>
      _$ToJsonFromBaseFromJson(json);
}

@freezed
sealed class CustomToJsonOverlap with _$CustomToJsonOverlap {
  const CustomToJsonOverlap._();
  const factory CustomToJsonOverlap.first(int a) = OverlapCase;
  const factory CustomToJsonOverlap.second(int a) = OverlapCaseToJsonExtra;
  const factory CustomToJsonOverlap.third(int a) = Extra_$OverlapCase;

  factory CustomToJsonOverlap.fromJson(Map<String, dynamic> json) =>
      _$CustomToJsonOverlapFromJson(json);

  Map<String, dynamic> toJson() {
    final that = this;
    return switch (that) {
      OverlapCase() => {'custom': that.a},
      OverlapCaseToJsonExtra() => _$OverlapCaseToJsonExtraToJson(that),
      Extra_$OverlapCase() => _$Extra_$OverlapCaseToJson(that),
    };
  }
}

@freezed
abstract class CustomToJsonNoFactory with _$CustomToJsonNoFactory {
  const CustomToJsonNoFactory._();
  const factory CustomToJsonNoFactory(int a) = _CustomToJsonNoFactory;

  Map<String, dynamic> toJson() => {
    ..._$CustomToJsonNoFactoryToJson(this as _CustomToJsonNoFactory),
    'extra': true,
  };
}

Map<String, dynamic> _callToJson<T>(
  Map<String, dynamic> Function(T) toJson,
  T value,
) => toJson(value);

@freezed
sealed class CustomToJsonTearOff with _$CustomToJsonTearOff {
  const CustomToJsonTearOff._();
  const factory CustomToJsonTearOff.first(int a) = TearOffFirst;
  const factory CustomToJsonTearOff.second(int a) = TearOffSecond;

  Map<String, dynamic> toJson() {
    final that = this;
    return switch (that) {
      TearOffFirst() => _callToJson(_$TearOffFirstToJson, that),
      TearOffSecond() => {'custom': that.a},
    };
  }
}

@JsonSerializable(createFactory: false)
class ToJsonUser {
  ToJsonUser(this.name);

  final String name;

  Map<String, dynamic> toJson() => _$ToJsonUserToJson(this);
}

Map<String, dynamic> _$ToJsonErrorToJson(String message) => {'error': message};

@freezed
sealed class SameNameAsOtherFunctions with _$SameNameAsOtherFunctions {
  const SameNameAsOtherFunctions._();
  const factory SameNameAsOtherFunctions.user(ToJsonUser user) = _ToJsonUser;
  const factory SameNameAsOtherFunctions.error(String message) = _ToJsonError;

  Map<String, dynamic> toJson() =>
      when(user: (user) => user.toJson(), error: _$ToJsonErrorToJson);
}

@freezed
@JsonSerializable(createFactory: false)
abstract class JsonSerializableOnClass with _$JsonSerializableOnClass {
  const JsonSerializableOnClass._();
  const factory JsonSerializableOnClass(int a) = _JsonSerializableOnClass;

  Map<String, dynamic> toJson() => {
    ..._$JsonSerializableOnClassToJson(this),
    'extra': a,
  };
}

@freezed
sealed class CustomToJsonWithMixin with _$CustomToJsonWithMixin {
  const CustomToJsonWithMixin._();
  const factory CustomToJsonWithMixin.first(int a) = CustomToJsonWithoutMixin;
  @With<ToJsonMixin>()
  const factory CustomToJsonWithMixin.second(int a) = CustomToJsonCaseMixin;

  factory CustomToJsonWithMixin.fromJson(Map<String, dynamic> json) =>
      _$CustomToJsonWithMixinFromJson(json);

  Map<String, dynamic> toJson() => {'custom': a};
}

typedef ToJsonAlias = ToJsonMixin;

mixin OtherMixin {}

@Freezed(toJson: false)
sealed class MixinWithoutPrivateConstructor
    with _$MixinWithoutPrivateConstructor {
  @With<ToJsonMixin>()
  const factory MixinWithoutPrivateConstructor.first(int a) = MixinFirst;
  @With.fromString('ToJsonMixin')
  const factory MixinWithoutPrivateConstructor.second(int a) = MixinSecond;
  @With.fromString('ToJsonAlias')
  const factory MixinWithoutPrivateConstructor.third(int a) = MixinThird;
  @With.fromString('OtherMixin, ToJsonMixin')
  const factory MixinWithoutPrivateConstructor.fourth(int a) = MixinFourth;

  Map<String, dynamic> toJson() => {'custom': a};
}
