import 'package:freezed_annotation/freezed_annotation.dart';

import 'class_modifiers_other.dart' hide PrefixedMixin;
import 'class_modifiers_other.dart' as other;

part 'class_modifiers.freezed.dart';
part 'class_modifiers.g.dart';

abstract final class FinalParent {
  const FinalParent();
}

base class BaseParent {
  const BaseParent();
}

base mixin BaseMixin {
  String get mixed => 'mixed';
}

typedef BaseMixinAlias = BaseMixin;

@freezed
abstract final class FinalChild extends FinalParent with _$FinalChild {
  const FinalChild._();
  const factory FinalChild(int a, {String? b}) = _FinalChild;

  factory FinalChild.fromJson(Map<String, dynamic> json) =>
      _$FinalChildFromJson(json);
}

@freezed
abstract final class FinalNoPrivateCtor with _$FinalNoPrivateCtor {
  const factory FinalNoPrivateCtor(int a) = _FinalNoPrivateCtor;
}

@freezed
abstract base class BaseNoPrivateCtor with _$BaseNoPrivateCtor {
  const factory BaseNoPrivateCtor(int a) = _BaseNoPrivateCtor;
}

@freezed
sealed class SealedExtendsFinal extends FinalParent with _$SealedExtendsFinal {
  const SealedExtendsFinal._();
  const factory SealedExtendsFinal(int a) = _SealedExtendsFinal;
}

@freezed
sealed class SealedUnion<T> extends ExternalBase with _$SealedUnion<T> {
  const SealedUnion._();
  const factory SealedUnion.first(T value) = SealedUnionFirst<T>;
  const factory SealedUnion.second(T value, int b) = SealedUnionSecond<T>;
}

@freezed
sealed class SealedImplementsBase
    with _$SealedImplementsBase
    implements BaseParent {
  const factory SealedImplementsBase(int a) = _SealedImplementsBase;
}

@freezed
sealed class SealedWithBaseMixin with BaseMixin, _$SealedWithBaseMixin {
  const SealedWithBaseMixin._();
  const factory SealedWithBaseMixin(int a) = _SealedWithBaseMixin;
}

@freezed
sealed class SealedIndirect extends SealedParent with _$SealedIndirect {
  const SealedIndirect._();
  const factory SealedIndirect(int a) = _SealedIndirect;
}

sealed class SealedParent extends FinalParent {
  const SealedParent();
}

@freezed
sealed class SealedInterfaceAndFinal extends InterfaceParent
    with _$SealedInterfaceAndFinal
    implements FinalParent {
  const SealedInterfaceAndFinal._();
  const factory SealedInterfaceAndFinal(int a) = _SealedInterfaceAndFinal;
}

@unfreezed
abstract base class BaseUnfreezed extends BaseParent with _$BaseUnfreezed {
  BaseUnfreezed._();
  factory BaseUnfreezed(int a) = _BaseUnfreezed;
}

@freezed
sealed class Decorated<T> with _$Decorated<T> {
  const factory Decorated.plain(int a) = DecoratedPlain<T>;

  @With<BaseMixin>()
  const factory Decorated.mixin(int a) = DecoratedMixin<T>;

  @With<BaseMixinAlias>()
  const factory Decorated.alias(int a) = DecoratedAlias<T>;

  @With.fromString('ExternalMixin<T>')
  const factory Decorated.fromString(int a) = DecoratedFromString<T>;

  @With.fromString('BaseMixinAlias')
  const factory Decorated.aliasFromString(int a) = DecoratedAliasFromString<T>;

  @With.fromString('other.PrefixedMixin')
  const factory Decorated.prefixed(int a) = DecoratedPrefixed<T>;

  @Implements<BaseParent>()
  const factory Decorated.interface(int a) = DecoratedInterface<T>;
}

interface class InterfaceParent {
  const InterfaceParent();
}

sealed class UnrestrictedSealedParent extends InterfaceParent {
  const UnrestrictedSealedParent();
}

@freezed
abstract interface class UnrestrictedInterface extends InterfaceParent
    with _$UnrestrictedInterface {
  const UnrestrictedInterface._();
  const factory UnrestrictedInterface(int a) = UnrestrictedInterfaceImpl;
}

@freezed
sealed class UnrestrictedSealed extends UnrestrictedSealedParent
    with _$UnrestrictedSealed {
  const UnrestrictedSealed._();
  const factory UnrestrictedSealed(int a) = UnrestrictedSealedImpl;
}
