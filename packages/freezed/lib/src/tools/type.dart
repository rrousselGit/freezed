import 'package:analyzer/dart/element/element.dart';
import 'package:analyzer/dart/element/nullability_suffix.dart';
import 'package:analyzer/dart/element/type.dart';
import 'package:analyzer_buffer/analyzer_buffer.dart';
import 'package:collection/collection.dart';

import 'imports.dart';

extension DartTypeX on DartType {
  bool get isDynamic2 {
    return this is DynamicType || this is InvalidType;
  }

  bool get isNullable {
    if (isDynamic2 ||
        isDartCoreNull ||
        nullabilitySuffix == NullabilitySuffix.question) {
      return true;
    }

    final that = this;
    if (that is TypeParameterType) return that.bound.isNullable;

    return false;
  }
}

extension BaseOrFinalElement on Element? {
  /// Whether this is a `base`/`final` type, or a `sealed` one inheriting that
  /// restriction from its supertypes.
  bool get isBaseOrFinal => _isBaseOrFinal({});

  bool _isBaseOrFinal(Set<Element?> visited) {
    if (!visited.add(this)) return false;

    return switch (this) {
      TypeAliasElement(:final aliasedType) =>
        aliasedType.element._isBaseOrFinal(visited),
      ClassElement(isBase: true) ||
      ClassElement(isFinal: true) ||
      MixinElement(isBase: true) => true,
      // The analyzer misses inherited restrictions if the supertype is declared
      // after its subtype.
      ClassElement(
        isSealed: true,
        :final supertype,
        :final interfaces,
        :final mixins,
      ) =>
        [
          ?supertype,
          ...interfaces,
          ...mixins,
        ].any((e) => e.element._isBaseOrFinal(visited)),
      _ => false,
    };
  }
}

/// Finds the element of a type written as source code, such as `prefix.Foo<T>`.
Element? lookupTypeElement(LibraryElement library, String source) {
  final names = source.split('<').first.split('.').map((e) => e.trim());

  var scope = library.firstFragment.scope;
  Element? element;
  for (final name in names) {
    element = scope.lookup(name).getter;
    if (element is PrefixElement) scope = element.scope;
  }
  return element;
}

/// Returns the [Element] for a given [DartType]
///
/// this is usually type.element, except if it is a typedef then it is
/// type.alias.element
Element? _getElementForType(DartType type) {
  if (type is InterfaceType) {
    return type.element;
  }
  if (type is FunctionType) {
    return type.alias?.element;
  }
  return null;
}

/// Renders a type based on its string + potential import alias
String resolveFullTypeStringFrom(LibraryElement originLibrary, DartType type) {
  try {
    return type.toCode();
  } on InvalidTypeException {
    // continue
  }

  final owner = originLibrary.firstFragment.prefixes.firstWhereOrNull((e) {
    return e.imports.any((l) {
      return l.importedLibrary!.anyTransitiveExport((library) {
        return library.id == _getElementForType(type)?.library?.id;
      });
    });
  });

  String? displayType = type.getDisplayString();

  // The parameter is a typedef in the form of
  // SomeTypedef typedef
  //
  // In this case the analyzer would expand that typedef using getDisplayString
  // For example for:
  //
  // typedef SomeTypedef = Function(String);
  //
  // it would generate:
  // 'dynamic Function(String)'
  //
  // Instead of 'SomeTypedef'
  if (type is FunctionType && type.alias?.element != null) {
    displayType = type.alias!.element.name!;
    if (type.alias!.typeArguments.isNotEmpty) {
      displayType += '<${type.alias!.typeArguments.join(', ')}>';
    }
    if (type.nullabilitySuffix == NullabilitySuffix.question) {
      displayType += '?';
    }
  }

  // The parameter is a Interface with a Type Argument that is not yet generated
  // In this case analyzer would set its type to InvalidType
  //
  // For example for:
  // List<ToBeGenerated> values,
  //
  // it would generate:  List<InvalidType>
  // instead of          List<dynamic>
  //
  // This a regression in analyzer 5.13.0
  if (type is InterfaceType &&
      type.typeArguments.any((e) => e is InvalidType)) {
    final dynamicType = type.element.library.typeProvider.dynamicType;
    var modified = type;
    modified.typeArguments..replaceWhere((t) => t is InvalidType, dynamicType);
    displayType = modified.getDisplayString();
  }

  if (owner != null) {
    return '${owner.name}.$displayType';
  }

  return displayType;
}

extension ReplaceWhereExtension<T> on List<T> {
  void replaceWhere(bool Function(T element) test, T replacement) {
    for (var index = 0; index < length; index++) {
      if (test(this[index])) {
        this[index] = replacement;
      }
    }
  }
}
