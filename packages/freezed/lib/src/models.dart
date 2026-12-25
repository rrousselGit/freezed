// NOTE: this does not _directly_ uses Freezed.
// To start the generator, first copy this file to /packages/_internal/models.dart
// Then run the generator for _internal, and copy the generated sources here.

import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/constant/value.dart';
import 'package:analyzer/dart/element/element.dart';
import 'package:analyzer/dart/element/nullability_suffix.dart';
import 'package:analyzer/dart/element/type.dart';
import 'package:analyzer_buffer/analyzer_buffer.dart';
import 'package:collection/collection.dart';
import 'package:freezed/src/ast.dart';
import 'package:freezed/src/freezed_generator.dart';
import 'package:freezed/src/parse_generator.dart';
import 'package:freezed/src/string.dart';
import 'package:freezed/src/templates/concrete_template.dart';
import 'package:freezed/src/templates/parameter_template.dart';
import 'package:freezed/src/templates/properties.dart';
import 'package:freezed/src/templates/prototypes.dart';
import 'package:freezed/src/tools/recursive_import_locator.dart';
import 'package:freezed/src/tools/type.dart';
import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:source_gen/source_gen.dart';

const _sentinel = _Sentinel();

class _Sentinel {
  const _Sentinel();
}

extension on Element {
  bool get hasJsonSerializable {
    return const TypeChecker.typeNamed(
      JsonSerializable,
      inPackage: 'json_annotation',
    ).hasAnnotationOf(this, throwOnUnresolved: false);
  }
}

extension on ConstructorElement {
  bool isFallbackUnion(String? fallbackConstructorName) {
    final constructorName = isDefaultConstructor(this) ? 'default' : name;
    return constructorName == fallbackConstructorName;
  }

  String unionValue(FreezedUnionCase? unionCase) {
    final annotation = const TypeChecker.typeNamed(
      FreezedUnionValue,
      inPackage: 'freezed_annotation',
    ).firstAnnotationOf(this, throwOnUnresolved: false);
    if (annotation != null) {
      return annotation.getField('value')!.toStringValue()!;
    }

    final constructorName = isDefaultConstructor(this) ? 'default' : name!;
    switch (unionCase) {
      case null:
      case FreezedUnionCase.none:
        return constructorName;
      case FreezedUnionCase.kebab:
        return constructorName.kebabCase;
      case FreezedUnionCase.pascal:
        return constructorName.pascalCase;
      case FreezedUnionCase.snake:
        return constructorName.snakeCase;
      case FreezedUnionCase.screamingSnake:
        return constructorName.screamingSnake;
    }
  }
}

const freezedType = TypeChecker.typeNamed(
  Freezed,
  inPackage: 'freezed_annotation',
);

/// A generated property that has for type a class generated using Freezed
///
/// This allows Freezed to support deep copy of the object.
/// This does include primitives like [int] and [List].
class DeepCloneableProperty {
  DeepCloneableProperty({
    required this.name,
    required this.typeName,
    required this.type,
    required this.nullable,
    required this.genericParameters,
  });

  static Iterable<DeepCloneableProperty> parseAll(
    AstNode constructorNode,
    Freezed globalConfigs,
  ) sync* {
    for (final parameterNode
        in constructorNode.constructorParameters.parameters) {
      if (constructorNode is PrimaryConstructorDeclaration &&
          !hasExplicitFieldDeclaration(parameterNode)) {
        continue;
      }

      final type = parseTypeSource(parameterNode);

      final parameter = parameterNode.declaredFragment!.element;

      final parameterType = parameter.type;
      if (parameterType is! InterfaceType) continue;
      final typeElement = parameterType.element;
      if (typeElement is! ClassElement) continue;

      final freezedAnnotation = freezedType.firstAnnotationOf(
        typeElement,
        throwOnUnresolved: false,
      );

      /// Handles classes annotated with Freezed
      if (freezedAnnotation == null) continue;

      final configs = ClassConfig.parseAnnotation(
        freezedAnnotation,
        globalConfigs,
      );
      // copyWith not enabled, so the property is not cloneable
      if (configs.copyWith == false) continue;

      yield DeepCloneableProperty(
        name: parameter.name!,
        type: type,
        nullable: parameter.type.isNullable,
        typeName: typeElement.name!,
        genericParameters: GenericsParameterTemplate(
          (parameter.type as InterfaceType).typeArguments
              .map((e) => e.getDisplayString())
              .toList(),
        ),
      );
    }
  }

  final String name;
  final String typeName;
  final String type;
  final bool nullable;
  final GenericsParameterTemplate genericParameters;

  DeepCloneableProperty Function({bool nullable}) get copyWith {
    return ({Object nullable = _sentinel}) {
      return DeepCloneableProperty(
        name: name,
        typeName: typeName,
        type: type,
        nullable: nullable == _sentinel ? this.nullable : nullable as bool,
        genericParameters: genericParameters,
      );
    };
  }
}

/// The information of a specific constructor of a class tagged with ``.
///
/// This only includes constructors where Freezed needs to generate something.

class ConstructorDetails {
  ConstructorDetails({
    required this.name,
    required this.unionValue,
    required this.isConst,
    required this.redirectedName,
    required this.parameters,
    required this.properties,
    required this.isDefault,
    required this.isFallback,
    required this.hasJsonSerializable,
    required this.createToJson,
    required this.fullName,
    required this.escapedName,
    required this.withDecorators,
    required this.implementsDecorators,
    required this.decorators,
    required this.deepCloneableProperties,
    required this.asserts,
    required this.isSynthetic,
  });

  static void _assertValidNormalConstructorUsage(
    ClassDeclaration declaration,
    AstNode constructor,
  ) {
    final freezedCtors = declaration.allConstructors
        .where(
          (e) =>
              e is ConstructorDeclaration &&
              e.factoryKeyword != null &&
              e.redirectedConstructor != null,
        )
        .cast<ConstructorDeclaration>();

    if (((constructor is ConstructorDeclaration &&
                constructor.factoryKeyword == null) ||
            constructor is PrimaryConstructorDeclaration) &&
        !constructor.isManualCtor &&
        freezedCtors.isNotEmpty) {
      throw InvalidGenerationSourceError(
        'Classes decorated with @freezed can only have a single non-factory constructor.',
        element: constructor.constructorElement,
      );
    }

    if (constructor.isManualCtor) {
      for (final param in constructor.constructorParameters.parameters) {
        if (param.isPositional) {
          for (final ctor in freezedCtors) {
            final hasMatchingParam = ctor.parameters.parameters.any(
              (e) => e.name?.lexeme == param.name?.lexeme,
            );
            if (hasMatchingParam) continue;

            throw InvalidGenerationSourceError('''
A non-factory constructor specified a positional parameter named ${param.name},
but at least one constructor does not have a matching parameter.

When specifying fields in non-factory constructor then specifying factory constructors, either:
- the parameter should be named
- or all constructors in the class should specify that parameter.
''', element: constructor.constructorElement);
          }
        }
      }
    }
  }

  static void _assertValidFreezedConstructorUsage(
    ConstructorDeclaration constructor, {
    required String className,
  }) {
    for (final parameter in constructor.parameters.parameters) {
      final parameterElement = parameter.declaredFragment?.element;
      if (parameterElement == null) continue;

      if (parameterElement.type.nullabilitySuffix !=
              NullabilitySuffix.question &&
          parameterElement.isOptional &&
          parameterElement.defaultValue == null &&
          !parameterElement.type.isDynamic2) {
        final ctorName = constructor.name == null ? '' : '.${constructor.name}';

        throw InvalidGenerationSourceError(
          'The parameter `${parameter.name}` of `$className$ctorName` is non-nullable but is neither required nor marked with @Default',
          element: parameter.declaredFragment?.element,
        );
      }
    }
  }

  static List<ConstructorDetails> parseAll(
    ClassDeclaration declaration,
    ClassConfig configs, {
    required Freezed globalConfigs,
    required List<CompilationUnit> unitsExcludingGeneratedFiles,
  }) {
    final result = <ConstructorDetails>[];

    final manualConstructor = declaration.manualConstructor;

    for (final constructor in declaration.allConstructors) {
      final String? redirectedName;
      if (constructor is ConstructorDeclaration) {
        if (constructor.factoryKeyword == null ||
            constructor.name?.lexeme == 'fromJson') {
          _assertValidNormalConstructorUsage(declaration, constructor);
          continue;
        }

        redirectedName = constructor.redirectedConstructor?.type.name.lexeme;

        if (redirectedName == null) {
          _assertValidNormalConstructorUsage(declaration, constructor);
          continue;
        }

        _assertValidFreezedConstructorUsage(
          constructor,
          className: declaration.namePart.typeName.lexeme,
        );
      } else if (constructor is PrimaryConstructorDeclaration) {
        _assertValidNormalConstructorUsage(declaration, constructor);
        continue;
      } else {
        continue;
      }

      final classDeclaredPropertyNames = declaration.properties
          .map((e) => e.$2.name.lexeme)
          .toSet();

      final nonFreezedProperties = {
        ...classDeclaredPropertyNames,
        ...?manualConstructor?.constructorParameters.parameters
            .where(hasExplicitFieldDeclaration)
            .map((FormalParameter e) => e.declaredFragment!.element.name!),
      };

      final allProperties = [
        for (final parameter in constructor.constructorParameters.parameters)
          if (constructor is! PrimaryConstructorDeclaration ||
              hasExplicitFieldDeclaration(parameter))
            Property.fromFormalParameter(
              parameter,
              addImplicitFinal: configs.annotation.addImplicitFinal,
              isSynthetic: !nonFreezedProperties.contains(
                parameter.name!.lexeme,
              ),
            ),
      ];

      final isEjected = unitsExcludingGeneratedFiles.any(
        (e) => e.declarations
            .whereType<ClassDeclaration>()
            .map((e) => e.namePart.typeName.lexeme)
            .contains(redirectedName),
      );

      result.add(
        ConstructorDetails(
          asserts: AssertAnnotation.parseAll(constructor.constructorElement)
              .toList(),
          isSynthetic: !isEjected,
          name: constructor.constructorNamePart ?? '',
          unionValue: constructor.constructorElement.unionValue(
            configs.annotation.unionValueCase,
          ),
          isConst: constructor.constKeyword != null,
          fullName: constructor.constructorFullName,
          escapedName: constructor.constructorEscapedName,
          properties: allProperties,
          decorators: constructor.metadata
              .where((Annotation element) {
                final elementSourceUri =
                    element.element?.baseElement.library?.uri;

                final isFreezedAnnotation =
                    elementSourceUri != null &&
                    elementSourceUri.scheme == 'package' &&
                    elementSourceUri.pathSegments.isNotEmpty &&
                    elementSourceUri.pathSegments.first == 'freezed_annotation';

                return !isFreezedAnnotation;
              })
              .map((Annotation e) => e.toSource())
              .toList(),
          withDecorators: WithAnnotation.parseAll(
            constructor.constructorElement,
          ).toSet().toList(),
          implementsDecorators: ImplementsAnnotation.parseAll(
            constructor.constructorElement,
          ).toSet().toList(),
          isDefault: isDefaultConstructor(constructor.constructorElement),
          hasJsonSerializable:
              constructor.constructorElement.hasJsonSerializable,
          createToJson: configs.hasCustomToJson
              ? _usesToJsonFunction(
                      redirectedName,
                      unitsExcludingGeneratedFiles,
                    ) &&
                    (configs.toJson ||
                        configs.canCreateToJson &&
                            !isEjected &&
                            !constructor
                                .constructorElement
                                .hasJsonSerializable &&
                            !_hasToJsonFunction(
                              redirectedName,
                              unitsExcludingGeneratedFiles,
                            ))
              : configs.toJson,
          isFallback: constructor.constructorElement.isFallbackUnion(
            configs.annotation.fallbackUnion,
          ),
          deepCloneableProperties: DeepCloneableProperty.parseAll(
            constructor,
            globalConfigs,
          ).toList(),
          parameters: ParametersTemplate.fromParameterList(
            constructor.constructorParameters.parameters,
            addImplicitFinal: configs.annotation.addImplicitFinal,
            isFromPrimaryConstructor:
                constructor is PrimaryConstructorDeclaration,
          ),
          redirectedName: redirectedName,
        ),
      );
    }

    if (configs.annotation.fallbackUnion != null &&
        result.none((c) => c.isFallback)) {
      throw InvalidGenerationSourceError(
        'Fallback union was specified but no ${configs.annotation.fallbackUnion} constructor exists.',
        element: declaration.declaredFragment!.element,
      );
    }

    return result;
  }

  static String _publicName(String className) =>
      className.replaceFirst(RegExp('^_*'), '');

  /// Whether the library refers to the `_$MyClassToJson` of [className].
  static bool _usesToJsonFunction(
    String className,
    List<CompilationUnit> units,
  ) {
    final function = RegExp.escape('_\$${_publicName(className)}ToJson');
    final regExp = RegExp('(?<![\\w\$])$function(?![\\w\$])');

    return units.any((e) => e.toSource().contains(regExp));
  }

  /// Whether the `_$MyClassToJson` of [className] exists without Freezed, either
  /// written by hand or generated for another class with the same public name.
  static bool _hasToJsonFunction(
    String className,
    List<CompilationUnit> units,
  ) {
    final publicName = _publicName(className);

    return units
        .expand((e) => e.declarations)
        .any(
          (e) => switch (e) {
            FunctionDeclaration() => e.name.lexeme == '_\$${publicName}ToJson',
            ClassDeclaration() =>
              _publicName(e.namePart.typeName.lexeme) == publicName &&
                  e.declaredFragment!.element.hasJsonSerializable,
            _ => false,
          },
        );
  }

  final String name;
  final String unionValue;
  final bool isConst;
  final String redirectedName;
  final ParametersTemplate parameters;
  final List<Property> properties;
  final bool isDefault;
  final bool isFallback;
  final bool hasJsonSerializable;

  /// Whether Freezed should ask json_serializable to generate `_$MyClassToJson`.
  final bool createToJson;
  final String fullName;
  final String escapedName;
  final List<WithAnnotation> withDecorators;
  final List<ImplementsAnnotation> implementsDecorators;
  final List<String> decorators;
  final List<DeepCloneableProperty> deepCloneableProperties;
  final List<AssertAnnotation> asserts;
  final bool isSynthetic;

  String get callbackName => constructorNameToCallbackName(name);

  bool isSyntheticParam({required String param}) {
    return properties
            .where((element) => element.name == param)
            .firstOrNull
            ?.isSynthetic ??
        false;
  }
}

bool hasExplicitFieldDeclaration(FormalParameter parameter) {
  return parameter.isFinal ||
      parameter is FieldFormalParameter ||
      parameter is SuperFormalParameter ||
      parameter.varKeyword != null;
}

class MapConfig {
  MapConfig({
    required this.map,
    required this.mapOrNull,
    required this.maybeMap,
  });

  final bool map;
  final bool mapOrNull;
  final bool maybeMap;
}

class WhenConfig {
  WhenConfig({
    required this.when,
    required this.whenOrNull,
    required this.maybeWhen,
  });

  final bool when;
  final bool whenOrNull;
  final bool maybeWhen;
}

class ImplementsAnnotation {
  ImplementsAnnotation({required this.type});

  static Iterable<ImplementsAnnotation> parseAll(
    ConstructorElement constructor,
  ) sync* {
    for (final meta in const TypeChecker.typeNamed(
      Implements,
      inPackage: 'freezed_annotation',
    ).annotationsOf(constructor, throwOnUnresolved: false)) {
      final stringType = meta.getField('stringType');
      if (stringType?.isNull == false) {
        yield ImplementsAnnotation(type: stringType!.toStringValue()!);
      } else {
        yield ImplementsAnnotation(
          type: resolveFullTypeStringFrom(
            constructor.library,
            (meta.type! as InterfaceType).typeArguments.single,
          ),
        );
      }
    }
  }

  final String type;
}

class WithAnnotation {
  WithAnnotation({required this.type, required this.hasToJson});

  static Iterable<WithAnnotation> parseAll(
    ConstructorElement constructor,
  ) sync* {
    for (final metadata in constructor.metadata.annotations) {
      if (!metadata.isWith) continue;
      final object = metadata.computeConstantValue()!;

      final stringType = object.getField('stringType');
      if (stringType?.isNull == false) {
        final type = stringType!.toStringValue()!;

        yield WithAnnotation(
          type: type,
          hasToJson: RegExp(r'[\w$]+').allMatches(type).any((match) {
            final types = constructor.library
                .findAllAvailableTopLevelElements()
                .where((e) => e.name == match[0])
                .map(
                  (e) => switch (e) {
                    InterfaceElement() => e.thisType,
                    TypeAliasElement() => e.aliasedType,
                    _ => null,
                  },
                );
            return types.isEmpty || types.any(_hasToJson);
          }),
        );
      } else {
        final type = (object.type! as InterfaceType).typeArguments.single;

        yield WithAnnotation(
          type: resolveFullTypeStringFrom(constructor.library, type),
          hasToJson: _hasToJson(type),
        );
      }
    }
  }

  static bool _hasToJson(DartType? type) =>
      type is InterfaceType &&
      type.lookUpMethod('toJson', type.element.library, concrete: true) != null;

  final String type;

  /// Whether the mixin implements `toJson`.
  ///
  /// Also `true` if [type] is a string with a name that cannot be resolved, such
  /// as an import prefix or a mixin created by another generator.
  final bool hasToJson;
}

class AssertAnnotation {
  AssertAnnotation({required this.code, required this.message});

  static Iterable<AssertAnnotation> parseAll(ConstructorElement element) sync* {
    for (final meta in const TypeChecker.typeNamed(
      Assert,
      inPackage: 'freezed_annotation',
    ).annotationsOf(element)) {
      yield AssertAnnotation(
        code: meta.getField('eval')!.toStringValue()!,
        message: meta.getField('message')!.toStringValue(),
      );
    }
  }

  final String code;
  final String? message;

  @override
  String toString() {
    if (message != null) {
      return "assert($code, '$message')";
    }
    return 'assert($code)';
  }
}

class ConstructorInvocation {
  ConstructorInvocation({
    required this.name,
    required this.positional,
    required this.named,
  });
  final String? name;
  final List<String> positional;
  final List<String> named;
}

class CopyWithTarget {
  CopyWithTarget({required this.parameters, required this.name});
  final ParametersTemplate parameters;
  final String? name;
}

extension on NamedType {
  bool isSuperMixin(ClassDeclaration declaration) =>
      name.lexeme == '_\$${declaration.namePart.typeName.lexeme.public}';
}

class Class {
  Class({
    required this.name,
    required this.options,
    required this.concretePropertiesName,
    required this.constructors,
    required this.deepCloneableProperties,
    required this.genericsDefinitionTemplate,
    required this.genericsParameterTemplate,
    required this.superCall,
    required this.properties,
    required this.copyWithTarget,
    required this._node,
  });

  final String name;
  final ClassConfig options;
  final List<String> concretePropertiesName;
  final List<ConstructorDetails> constructors;
  final List<DeepCloneableProperty> deepCloneableProperties;
  final GenericsDefinitionTemplate genericsDefinitionTemplate;
  final GenericsParameterTemplate genericsParameterTemplate;
  final ConstructorInvocation? superCall;
  final CopyWithTarget? copyWithTarget;
  final PropertyList properties;
  final ClassDeclaration _node;
  final Set<Class> parents = {};

  LibraryElement get library => _node.declaredFragment!.element.library;

  /// Whether json_serializable is used on the generated classes.
  bool get usesJson =>
      options.fromJson ||
      options.toJson ||
      constructors.any((e) => e.createToJson);

  static Class _from(
    ClassDeclaration declaration,
    ClassConfig configs, {
    required Freezed globalConfigs,
    required List<CompilationUnit> unitsExcludingGeneratedFiles,
  }) {
    final privateCtor = declaration.manualConstructor;

    final constructors = ConstructorDetails.parseAll(
      declaration,
      configs,
      globalConfigs: globalConfigs,
      unitsExcludingGeneratedFiles: unitsExcludingGeneratedFiles,
    );

    if (constructors.isNotEmpty) {
      for (final field in declaration.declaredFragment!.element.fields) {
        _assertValidFieldUsage(
          field,
          shouldUseExtends: privateCtor != null,
          allowMutableProperties:
              !(configs.annotation.makeCollectionsUnmodifiable ??
                  globalConfigs.makeCollectionsUnmodifiable ??
                  true),
        );
      }
    }

    if (configs.hasCustomToJson &&
        privateCtor == null &&
        constructors.any(
          (e) => e.isSynthetic && e.withDecorators.none((e) => e.hasToJson),
        )) {
      throw InvalidGenerationSourceError(
        'Classes with a custom toJson must define a MyClass._() constructor.',
        element: declaration.declaredFragment?.element,
        node: declaration,
      );
    }

    final has$ClassMixin =
        declaration.withClause?.mixinTypes.any(
          (e) => e.isSuperMixin(declaration),
        ) ??
        false;
    if (!has$ClassMixin) {
      throw InvalidGenerationSourceError(
        'Classes using @freezed must use `with _\$${declaration.namePart.typeName.lexeme.public}`.',
        element: declaration.declaredFragment?.element,
        node: declaration,
      );
    }

    if (constructors.isNotEmpty &&
        privateCtor == null &&
        (declaration.extendsClause != null ||
            declaration.withClause!.mixinTypes.length > 1)) {
      throw InvalidGenerationSourceError(
        'Classes using extends/with must define a MyClass._() constructor.',
        element: declaration.declaredFragment?.element,
        node: declaration.extendsClause ?? declaration.withClause,
      );
    }

    final properties = PropertyList()
      ..readableProperties.addAll(
        _computeReadableProperties(declaration, constructors),
      );
    properties.cloneableProperties.addAll(
      _computeCloneableProperties(declaration, constructors, configs).where(
        (cloneable) =>
            properties.readableProperties.any((e) => e.name == cloneable.name),
      ),
    );

    final copyWithEnabled =
        (configs.annotation.copyWith ?? globalConfigs.copyWith ?? true);
    final copyWithTarget = (copyWithEnabled && constructors.length <= 1)
        ? declaration.copyWithTarget
        : null;

    // Fieldless primary classes have no callable copyWith to validate.
    if (copyWithTarget != null &&
        (copyWithTarget is! PrimaryConstructorDeclaration ||
            properties.cloneableProperties.isNotEmpty)) {
      // Check for missing required parameters on the copyWith target.
      for (final param in copyWithTarget.constructorParameters.parameters) {
        if (param.isOptional) continue;

        final cloneableProperty = properties.cloneableProperties
            .firstWhereOrNull((e) => e.name == param.name?.lexeme);
        if (cloneableProperty == null) {
          throw InvalidGenerationSourceError(
            '''
The class ${declaration.namePart.typeName.lexeme} requested a copyWith implementation, yet the parameter `${param.name}` is not cloneable.

To fix, either:
- Disable copyWith using @Freezed(copyWith: false)
- Make `${param.name}` optional
- Make sure `this.${param.name}` is accessible from the copyWith method
''',
            element: declaration.declaredFragment?.element,
            node: declaration,
          );
        }
      }
    }

    final copyWithInvocation = copyWithTarget == null
        ? null
        : CopyWithTarget(
            name: copyWithTarget.constructorNamePart,
            parameters: ParametersTemplate.fromParameterList(
              // Keep positional slots even when they are not cloneable.
              copyWithTarget.constructorParameters.parameters.where((
                FormalParameter e,
              ) {
                return e.isOptionalPositional ||
                    properties.cloneableProperties.any(
                      (p) => p.name == e.name!.lexeme,
                    );
              }),
              addImplicitFinal: configs.annotation.addImplicitFinal,
              isFromPrimaryConstructor:
                  copyWithTarget is PrimaryConstructorDeclaration,
            ),
          );

    final superCall = privateCtor == null
        ? (declaration.primaryConstructor != null
              ? ConstructorInvocation(
                  name:
                      declaration.primaryConstructor!.constructorNamePart ?? '',
                  positional: declaration
                      .primaryConstructor!
                      .constructorParameters
                      .parameters
                      .where((FormalParameter e) => e.isPositional)
                      .map((FormalParameter e) => e.name!.lexeme)
                      .toList(),
                  named: declaration
                      .primaryConstructor!
                      .constructorParameters
                      .parameters
                      .where((FormalParameter e) => e.isNamed)
                      .map((FormalParameter e) => e.name!.lexeme)
                      .toList(),
                )
              : null)
        : ConstructorInvocation(
            name: privateCtor.constructorNamePart ?? '',
            positional: privateCtor.constructorParameters.parameters
                .where((FormalParameter e) => e.isPositional)
                .map((FormalParameter e) => e.name!.lexeme)
                .toList(),
            named: privateCtor.constructorParameters.parameters
                .where((FormalParameter e) => e.isNamed)
                .map((FormalParameter e) => e.name!.lexeme)
                .toList(),
          );

    return Class(
      node: declaration,
      name: declaration.namePart.typeName.lexeme,
      copyWithTarget: copyWithInvocation,
      properties: properties,
      superCall: superCall,
      options: configs,
      constructors: constructors,
      deepCloneableProperties:
          constructors.firstOrNull?.deepCloneableProperties ??
          (copyWithTarget == null
              ? const []
              : DeepCloneableProperty.parseAll(
                  copyWithTarget,
                  globalConfigs,
                ).toList()),
      concretePropertiesName: [
        for (final p in declaration.declaredFragment!.element.fields)
          if (!p.isStatic) p.name!,
      ],
      genericsDefinitionTemplate: GenericsDefinitionTemplate.fromGenericElement(
        declaration.declaredFragment!.element.typeParameters,
      ),
      genericsParameterTemplate: GenericsParameterTemplate.fromGenericElement(
        declaration.declaredFragment!.element.typeParameters,
      ),
    );
  }

  static Iterable<Class> parseAll(
    List<CompilationUnit> units,
    List<AnnotationMeta> annotations,
    Library library, {
    required Freezed globalConfigs,
  }) {
    final unitsExcludingGeneratedFiles = units
        .where(
          (element) => !element.declaredFragment!.source.fullName.endsWith(
            '.freezed.dart',
          ),
        )
        .toList();

    final classes = annotations.map((e) {
      final annotation = e.annotation;
      final declaration = e.declaration;

      if (declaration is! ClassDeclaration) {
        throw InvalidGenerationSourceError(
          '@freezed can only be applied on classes.',
          element: declaration.declaredFragment?.element,
        );
      }

      final configs = ClassConfig.from(
        annotation,
        declaration,
        globalConfigs,
        library: library,
      );

      return Class._from(
        declaration,
        configs,
        globalConfigs: globalConfigs,
        unitsExcludingGeneratedFiles: unitsExcludingGeneratedFiles,
      );
    });
    final classMap = {for (final c in classes) c.name: c};

    for (final clazz in classMap.values) {
      // If a Freezed class redirects to another Freezed class, mark it as a parent
      for (final constructor in clazz.constructors) {
        if (constructor.isSynthetic) continue;

        final target = classMap[constructor.redirectedName];
        if (target == null) continue;

        target.parents.add(clazz);
      }

      // If a Freezed class extends another Freezed class, mark it as a parent
      final superTypes = [
        if (clazz._node.extendsClause case final extend?) extend.superclass,
        ...?clazz._node.implementsClause?.interfaces,
        ...?clazz._node.withClause?.mixinTypes,
      ].map((e) => e.name.lexeme);

      for (final superType in superTypes) {
        final superTypeClass = classMap[superType];
        if (superTypeClass == null) continue;

        clazz.parents.add(superTypeClass);
      }
    }

    return classMap.values;
  }

  static Iterable<Property> _computeCloneableProperties(
    ClassDeclaration declaration,
    List<ConstructorDetails> constructorsNeedsGeneration,
    ClassConfig configs,
  ) sync* {
    if (constructorsNeedsGeneration.isNotEmpty) {
      yield* _commonParametersBetweenAllConstructors(
        constructorsNeedsGeneration,
      ).cloneableProperties;
      return;
    }

    // Pick `(default ?? _)` constructor
    final targetConstructor = declaration.copyWithTarget;
    if (targetConstructor == null) return;

    for (final parameter
        in targetConstructor.constructorParameters.parameters) {
      if (targetConstructor is PrimaryConstructorDeclaration &&
          !hasExplicitFieldDeclaration(parameter)) {
        continue;
      }

      yield Property.fromFormalParameter(
        parameter,
        addImplicitFinal: configs.annotation.addImplicitFinal,
        isSynthetic: false,
      );
    }
  }

  static Iterable<Property> _computeReadableProperties(
    ClassDeclaration declaration,
    List<ConstructorDetails> constructorsNeedsGeneration,
  ) sync* {
    final typesMap =
        <
          String,
          List<
            ({
              TypeAnnotation? type,
              DartType? resolvedType,
              String? doc,
              bool isFinal,
              bool isSynthetic,
              List<String> decorators,
            })?
          >
        >{};
    void setForName({
      required String name,
      required TypeAnnotation? type,
      DartType? resolvedType,
      required int index,
      required String? doc,
      required bool isFinal,
      required bool isSynthetic,
      required List<String> decorators,
    }) {
      final list = typesMap.putIfAbsent(
        name,
        () => List.filled(constructorsNeedsGeneration.length + 1, null),
      );
      list[index] = (
        type: type,
        resolvedType: resolvedType,
        doc: doc,
        isFinal: isFinal,
        isSynthetic: isSynthetic,
        decorators: decorators,
      );
    }

    final properties = declaration.properties;

    for (final property in properties) {
      setForName(
        name: property.$2.name.lexeme,
        type: property.$1.fields.type,
        index: 0,
        doc: property.$1.documentation,
        isFinal: property.$1.fields.isFinal,
        isSynthetic: false,
        decorators: parseDecorators(
          property.$1.declaredFragment?.element.metadata.annotations ?? [],
        ),
      );
    }

    if (declaration.primaryConstructor case final primaryCtor?) {
      for (final parameter in primaryCtor.constructorParameters.parameters) {
        if (!hasExplicitFieldDeclaration(parameter)) continue;
        final name = parameter.name!.lexeme;
        // Field formals refer to declarations already collected above.
        if (parameter is FieldFormalParameter && typesMap.containsKey(name)) {
          continue;
        }

        final classElement = declaration.declaredFragment!.element;
        final getter = parameter is SuperFormalParameter
            ? classElement.thisType.lookUpGetter(name, classElement.library)
            : null;
        // Forwarding a constructor argument does not imply a readable property.
        if (parameter is SuperFormalParameter && getter == null) continue;

        setForName(
          name: name,
          type: parameter.type,
          resolvedType:
              getter?.returnType ?? parameter.declaredFragment?.element.type,
          index: 0,
          doc: parameter.documentation,
          isFinal: parameter.isFinal || parameter.varKeyword == null,
          isSynthetic: false,
          decorators: parseDecorators(
            parameter.declaredFragment?.element.metadata.annotations ?? [],
          ),
        );
      }
    }

    for (final (index, freezedCtor) in constructorsNeedsGeneration.indexed) {
      final ctor = declaration.allConstructors
          .where((e) => (e.constructorNamePart ?? '') == freezedCtor.name)
          .first;

      for (final parameter in ctor.constructorParameters.parameters) {
        if (ctor is PrimaryConstructorDeclaration &&
            !hasExplicitFieldDeclaration(parameter)) {
          continue;
        }

        final freezedParameter = freezedCtor.parameters.allParameters
            .where((e) => e.name == parameter.name?.lexeme)
            .first;

        setForName(
          name: parameter.name!.lexeme,
          type: parameter.type,
          index: index + 1,
          isSynthetic: freezedParameter.isSynthetic,
          doc: parameter.documentation,
          isFinal: freezedParameter.isFinal,
          decorators: freezedParameter.decorators,
        );
      }
    }

    late final typeSystem =
        declaration.declaredFragment!.element.library.typeSystem;
    late final typeProvider =
        declaration.declaredFragment!.element.library.typeProvider;

    fieldLoop:
    for (final entry in typesMap.entries) {
      final name = entry.key;

      // late for: https://github.com/dart-lang/language/issues/4272
      late String typeString;
      String? doc;
      late bool isFinal;
      late DartType type;
      late List<String> decorators;
      late bool isSynthetic;
      switch (entry.value) {
        case []:
          throw AssertionError('Unreachable');
        // Only fields
        case [final fieldType?, ...]:
        // Only a single constructor and no field
        case [null, final fieldType?]:
          type =
              fieldType.resolvedType ??
              fieldType.type?.type ??
              typeProvider.dynamicType;
          try {
            typeString = type.toCode();
          } on InvalidTypeException {
            typeString = fieldType.type?.toSource() ?? type.toString();
          }
          doc = fieldType.doc;
          isFinal = fieldType.isFinal;
          decorators = fieldType.decorators;
          isSynthetic = fieldType.isSynthetic;
        case [...]:
          final fields = entry.value.skip(1);
          // Field not present in all constructors, so skip it as we can't read it from the interface.
          if (fields.contains(null)) continue fieldLoop;

          doc = fields.map((e) => e!.doc).nonNulls.firstOrNull;
          decorators = fields.expand((e) => e!.decorators).toSet().toList();
          isSynthetic = true;

          final typeSources = fields.map((e) => e?.type?.toSource()).toSet();
          if (typeSources.length == 1) {
            type = fields
                .map((e) => e!.type?.type ?? typeProvider.dynamicType)
                .first;
            // All constructors use the exact same type. No need to check lower-bounds,
            // and we can paste the type in the generated source directly.
            try {
              typeString = type.toCode();
            } on InvalidTypeException {
              typeString = typeSources.single ?? type.toString();
            }
            isFinal = fields.any((e) => e!.isFinal);

            break;
          }

          type = fields
              .map((e) => e!.type?.type ?? typeProvider.dynamicType)
              .reduce((a, b) => typeSystem.leastUpperBound(a, b));
          isFinal = true;

          typeString = resolveFullTypeStringFrom(
            declaration.declaredFragment!.element.library,
            type,
          );
      }

      yield Property(
        name: name,
        type: type,
        typeDisplayString: typeString,
        isFinal: isFinal,
        isSynthetic: isSynthetic,
        decorators: decorators,
        defaultValueSource: null,
        doc: doc ?? '',
        hasJsonKey: false,
      );
    }
  }

  static PropertyList _commonParametersBetweenAllConstructors(
    List<ConstructorDetails> constructorsNeedsGeneration,
  ) {
    final result = PropertyList();
    if (constructorsNeedsGeneration.isEmpty) return result;

    if (constructorsNeedsGeneration case [final ctor]) {
      result.cloneableProperties.addAll(
        constructorsNeedsGeneration.first.parameters.allParameters
            .where((p) => ctor.properties.any((prop) => prop.name == p.name))
            .map((e) => Property.fromParameter(e, isSynthetic: true)),
      );
      result.readableProperties.addAll(
        result.cloneableProperties.where(
          (p) => ctor.isSyntheticParam(param: p.name),
        ),
      );
      return result;
    }

    parameterLoop:
    for (final parameter
        in constructorsNeedsGeneration.first.parameters.allParameters) {
      if (constructorsNeedsGeneration.first.properties.none(
        (p) => p.name == parameter.name,
      )) {
        continue parameterLoop;
      }

      final isSynthetic = constructorsNeedsGeneration.first.isSyntheticParam(
        param: parameter.name,
      );

      final library = parameter.parameterElement!.library!;

      var commonTypeBetweenAllUnionConstructors =
          parameter.parameterElement!.type;

      for (final constructor in constructorsNeedsGeneration) {
        final matchingParameter = constructor.parameters.allParameters
            .firstWhereOrNull((p) => p.name == parameter.name);
        // The property is not present in one of the union cases, so shouldn't
        // be present in the abstract class.
        if (matchingParameter == null) continue parameterLoop;

        commonTypeBetweenAllUnionConstructors = library.typeSystem
            .leastUpperBound(
              commonTypeBetweenAllUnionConstructors,
              matchingParameter.parameterElement!.type,
            );
      }

      final matchingParameters = constructorsNeedsGeneration
          .expand((element) => element.parameters.allParameters)
          .where((element) => element.name == parameter.name)
          .toList();

      final isFinal = matchingParameters.any(
        (element) =>
            element.isFinal ||
            element.parameterElement?.type !=
                commonTypeBetweenAllUnionConstructors,
      );

      final nonNullableCommonType = library.typeSystem.promoteToNonNull(
        commonTypeBetweenAllUnionConstructors,
      );

      final didDowncast = matchingParameters.any(
        (element) =>
            element.parameterElement?.type !=
            commonTypeBetweenAllUnionConstructors,
      );
      final didNonNullDowncast = matchingParameters.any(
        (element) =>
            element.parameterElement?.type !=
                commonTypeBetweenAllUnionConstructors &&
            element.parameterElement?.type != nonNullableCommonType,
      );
      final didNullDowncast = !didNonNullDowncast && didDowncast;

      final commonTypeString = resolveFullTypeStringFrom(
        library,
        commonTypeBetweenAllUnionConstructors,
      );

      final commonProperty = Property(
        isFinal: isFinal,
        type: commonTypeBetweenAllUnionConstructors,
        typeDisplayString: commonTypeString,
        name: parameter.name,
        decorators: parameter.decorators,
        defaultValueSource: parameter.defaultValueSource,
        doc: parameter.doc,
        hasJsonKey: false,
        isSynthetic: true,
      );

      if (isSynthetic) result.readableProperties.add(commonProperty);

      // For {int a, int b, int c} | {int a, int? b, double c}, allows:
      // copyWith({int a, int b})
      // - int? b is not allowed because `null` is not compatible with the
      //   first union case.
      // - num c is not allowed because num is not assignable int/double
      if (!didNonNullDowncast) {
        final copyWithType = didNullDowncast
            ? nonNullableCommonType
            : commonTypeBetweenAllUnionConstructors;

        result.cloneableProperties.add(
          Property(
            isFinal: isFinal,
            type: copyWithType,
            typeDisplayString: resolveFullTypeStringFrom(library, copyWithType),
            isSynthetic: true,
            name: parameter.name,
            decorators: parameter.decorators,
            defaultValueSource: parameter.defaultValueSource,
            doc: parameter.doc,
            hasJsonKey: false,
          ),
        );
      }
    }

    return result;
  }

  static void _assertValidFieldUsage(
    FieldElement field, {
    required bool shouldUseExtends,
    required bool allowMutableProperties,
  }) {
    if (field.isStatic) return;

    if (!allowMutableProperties && field.setter != null) {
      throw InvalidGenerationSourceError(
        'Classes decorated with @freezed cannot have mutable properties',
        element: field,
      );
    }

    // The field is a "Type get name => "
    if (!shouldUseExtends &&
        field.getter != null &&
        !field.getter!.isAbstract &&
        field.getter!.isOriginDeclaration) {
      throw InvalidGenerationSourceError(
        'Getters require a MyClass._() constructor',
        element: field,
      );
    }

    // The field is a "final name = "
    if (!shouldUseExtends && field.isFinal && field.hasInitializer) {
      throw InvalidGenerationSourceError(
        'Final variables require a MyClass._() constructor',
        element: field,
      );
    }
  }

  bool get hasSuperEqual => _node.hasSuperEqual;
  bool get hasSuperHashCode => _node.hasSuperHashCode;
  bool get isSealed => _node.sealedKeyword != null;

  String get escapedName {
    var generics = genericsParameterTemplate.typeParameters
        .map((e) => '\$$e')
        .join(', ');
    if (generics.isNotEmpty) {
      generics = '<$generics>';
    }

    final escapedElementName = name.replaceAll(r'$', r'\$');

    return '$escapedElementName$generics';
  }
}

class PropertyList {
  /// Properties that have a getter in the abstract class
  final List<Property> readableProperties = [];

  /// Properties that are visible on `copyWith`
  final List<Property> cloneableProperties = [];
}

class Library {
  Library({required this.hasJson, required this.hasDiagnostics});

  final bool hasJson;
  final bool hasDiagnostics;

  static Library from(List<CompilationUnit> units) {
    return Library(
      hasJson: units.any(
        (unit) =>
            unit.declaredFragment!.element.library.importsJsonSerializable,
      ),
      hasDiagnostics: units.any(
        (unit) => unit.declaredFragment!.element.library.importsDiagnosticable,
      ),
    );
  }
}

class ClassConfig {
  ClassConfig({
    required this.equal,
    required this.asString,
    required this.fromJson,
    required this.toJson,
    required this.hasCustomToJson,
    required this.canCreateToJson,
    required this.map,
    required this.when,
    required this.asUnmodifiableCollections,
    required this.genericArgumentFactories,
    required this.annotation,
  });

  static ClassConfig from(
    DartObject annotation,
    ClassDeclaration declaration,
    Freezed globalConfigs, {
    required Library library,
  }) {
    final resolvedAnnotation = parseAnnotation(annotation, globalConfigs);

    late final needsJsonSerializable = declaration.needsJsonSerializable(
      library,
    );

    final shouldGeneratePatterns = declaration.constructors
        .where(
          (e) => !e.isManualCtor && !(e.name?.lexeme ?? '').startsWith('_'),
        )
        .isNotEmpty;

    return ClassConfig(
      equal: resolvedAnnotation.equal ?? !declaration.hasCustomEquals,
      map: MapConfig(
        map: resolvedAnnotation.map?.map ?? shouldGeneratePatterns,
        mapOrNull: resolvedAnnotation.map?.mapOrNull ?? shouldGeneratePatterns,
        maybeMap: resolvedAnnotation.map?.maybeMap ?? shouldGeneratePatterns,
      ),
      when: WhenConfig(
        when: resolvedAnnotation.when?.when ?? shouldGeneratePatterns,
        whenOrNull:
            resolvedAnnotation.when?.whenOrNull ?? shouldGeneratePatterns,
        maybeWhen: resolvedAnnotation.when?.maybeWhen ?? shouldGeneratePatterns,
      ),
      asString:
          resolvedAnnotation.toStringOverride ?? !declaration.hasCustomToString,
      fromJson: resolvedAnnotation.fromJson ?? needsJsonSerializable,
      toJson: resolvedAnnotation.toJson ?? needsJsonSerializable,
      hasCustomToJson:
          resolvedAnnotation.toJson != true && declaration.hasCustomToJson,
      canCreateToJson: resolvedAnnotation.toJson ?? library.hasJson,
      asUnmodifiableCollections:
          resolvedAnnotation.makeCollectionsUnmodifiable!,
      genericArgumentFactories: resolvedAnnotation.genericArgumentFactories,
      annotation: resolvedAnnotation,
    );
  }

  static Freezed parseAnnotation(DartObject annotation, Freezed globalConfigs) {
    return Freezed(
      copyWith: annotation.decodeField(
        'copyWith',
        decode: (obj) => obj.toBoolValue(),
        orElse: () => globalConfigs.copyWith,
      ),
      makeCollectionsUnmodifiable: annotation.decodeField(
        'makeCollectionsUnmodifiable',
        decode: (obj) => obj.toBoolValue(),
        orElse: () => globalConfigs.makeCollectionsUnmodifiable,
      ),
      equal: annotation.decodeField(
        'equal',
        decode: (obj) => obj.toBoolValue(),
        orElse: () => globalConfigs.equal,
      ),
      fallbackUnion: annotation.decodeField(
        'fallbackUnion',
        decode: (obj) => obj.toStringValue(),
        orElse: () => globalConfigs.fallbackUnion,
      ),
      fromJson: annotation.decodeField(
        'fromJson',
        decode: (obj) => obj.toBoolValue(),
        orElse: () => globalConfigs.fromJson,
      ),
      addImplicitFinal: annotation.getField('addImplicitFinal')!.toBoolValue()!,
      toJson: annotation.decodeField(
        'toJson',
        decode: (obj) => obj.toBoolValue(),
        orElse: () => globalConfigs.toJson,
      ),
      genericArgumentFactories: annotation.decodeField(
        'genericArgumentFactories',
        decode: (obj) => obj.toBoolValue()!,
        orElse: () => globalConfigs.genericArgumentFactories,
      ),
      toStringOverride: annotation.decodeField(
        'toStringOverride',
        decode: (obj) => obj.toBoolValue(),
        orElse: () => globalConfigs.toStringOverride,
      ),
      unionKey: annotation
          .decodeField(
            'unionKey',
            decode: (obj) => obj.toStringValue(),
            orElse: () => globalConfigs.unionKey,
          )
          ?.replaceAll("'", r"\'")
          .replaceAll(r'$', r'\$'),
      unionValueCase: annotation.decodeField(
        'unionValueCase',
        decode: (obj) {
          final enumIndex = obj.getField('index')?.toIntValue();
          if (enumIndex == null) return null;
          return FreezedUnionCase.values[enumIndex];
        },
        orElse: () => globalConfigs.unionValueCase,
      ),
      when: annotation.decodeField(
        'when',
        decode: (obj) {
          return FreezedWhenOptions(
            when: obj.decodeField(
              'when',
              decode: (obj) => obj.toBoolValue(),
              orElse: () => globalConfigs.when?.when,
            ),
            maybeWhen: obj.decodeField(
              'maybeWhen',
              decode: (obj) => obj.toBoolValue(),
              orElse: () => globalConfigs.when?.maybeWhen,
            ),
            whenOrNull: obj.decodeField(
              'whenOrNull',
              decode: (obj) => obj.toBoolValue(),
              orElse: () => globalConfigs.when?.whenOrNull,
            ),
          );
        },
        orElse: () => globalConfigs.when,
      ),
      map: annotation.decodeField(
        'map',
        decode: (obj) {
          return FreezedMapOptions(
            map: obj.decodeField(
              'map',
              decode: (obj) => obj.toBoolValue(),
              orElse: () => globalConfigs.map?.map,
            ),
            maybeMap: obj.decodeField(
              'maybeMap',
              decode: (obj) => obj.toBoolValue(),
              orElse: () => globalConfigs.map?.maybeMap,
            ),
            mapOrNull: obj.decodeField(
              'mapOrNull',
              decode: (obj) => obj.toBoolValue(),
              orElse: () => globalConfigs.map?.mapOrNull,
            ),
          );
        },
        orElse: () => globalConfigs.map,
      ),
    );
  }

  final bool equal;
  final bool asString;
  final bool fromJson;
  final bool toJson;

  /// Whether the class declares its own `toJson` and should keep it.
  ///
  /// Always `false` when `toJson` is explicitly enabled.
  final bool hasCustomToJson;

  /// Whether a custom `toJson` can use the functions of json_serializable.
  ///
  /// Always `false` when `toJson` is explicitly disabled.
  final bool canCreateToJson;
  final MapConfig map;
  final WhenConfig when;
  final bool asUnmodifiableCollections;
  final bool genericArgumentFactories;
  final Freezed annotation;
}

extension AstNodeConstructorX on AstNode {
  bool get isManualCtor {
    final self = this;
    if (self is ConstructorDeclaration) {
      return self.name?.lexeme == '_' && self.factoryKeyword == null;
    } else if (self is PrimaryConstructorDeclaration) {
      return self.constructorName?.name.lexeme == '_';
    }
    return false;
  }

  FormalParameterList get constructorParameters {
    final self = this;
    if (self is ConstructorDeclaration) {
      return self.parameters;
    } else if (self is PrimaryConstructorDeclaration) {
      return self.formalParameters;
    }
    throw StateError('Unknown node type $runtimeType');
  }

  String? get constructorNamePart {
    final self = this;
    if (self is ConstructorDeclaration) {
      return self.name?.lexeme;
    } else if (self is PrimaryConstructorDeclaration) {
      return self.constructorName?.name.lexeme;
    }
    return null;
  }

  ConstructorElement get constructorElement {
    final self = this;
    if (self is ConstructorDeclaration) {
      return self.declaredFragment!.element;
    } else if (self is PrimaryConstructorDeclaration) {
      return (self as dynamic).declaredFragment!.element as ConstructorElement;
    }
    throw StateError('Unknown node type $runtimeType');
  }

  String get constructorFullName {
    final self = this;
    final element = self.constructorElement;
    final classElement = element.enclosingElement;

    var generics = classElement.typeParameters
        .map((e) => '\$${e.name}')
        .join(', ');
    if (generics.isNotEmpty) {
      generics = '<$generics>';
    }

    final className = classElement.enclosingElement.name;
    final constructorName = self.constructorNamePart;

    return constructorName == null
        ? '$className$generics'
        : '$className$generics.$constructorName';
  }

  String get constructorEscapedName {
    final self = this;
    final element = self.constructorElement;
    final classElement = element.enclosingElement;

    var generics = classElement.typeParameters
        .map((e) => '\$${e.name}')
        .join(', ');
    if (generics.isNotEmpty) {
      generics = '<$generics>';
    }

    final escapedElementName = classElement.name!.replaceAll(r'$', r'\$');
    final constructorName = self.constructorNamePart;
    final escapedConstructorName = constructorName?.replaceAll(r'$', r'\$');

    return escapedConstructorName == null
        ? '$escapedElementName$generics'
        : '$escapedElementName$generics.$escapedConstructorName';
  }
}

extension ClassDeclarationX on ClassDeclaration {
  PrimaryConstructorDeclaration? get primaryConstructor {
    for (final child in childEntities) {
      if (child is PrimaryConstructorDeclaration) {
        return child;
      }
    }
    return null;
  }

  List<AstNode> get allConstructors {
    return [
      if (primaryConstructor case final primary?) primary,
      ...constructors,
    ];
  }

  /// Pick either Class(), Class._() or the first constructor found, in that order.
  AstNode? get copyWithTarget {
    final all = allConstructors;
    return all.fold<AstNode?>(null, (acc, ctor) {
          final ctorName = ctor.constructorNamePart;
          if (ctorName == null) return ctor;
          if (ctorName == '_') return acc ?? ctor;
          return acc;
        }) ??
        all.firstOrNull;
  }

  AstNode? get manualConstructor {
    final primary = primaryConstructor;
    if (primary != null && primary.isManualCtor) {
      return primary;
    }
    return constructors.where((e) => e.isManualCtor).firstOrNull;
  }

  Iterable<ConstructorDeclaration> get constructors {
    final that = body;
    switch (that) {
      case BlockClassBody():
        return that.members.whereType<ConstructorDeclaration>();
      default:
        return const [];
    }
  }

  Iterable<(FieldDeclaration, VariableDeclaration)> get properties {
    final that = body;
    switch (that) {
      case BlockClassBody():
        return that.members
            .whereType<FieldDeclaration>()
            .where((e) => !e.isStatic)
            .expand((e) => e.fields.variables.map((f) => (e, f)));
      default:
        return const [];
    }
  }

  bool needsJsonSerializable(Library library) {
    if (!library.hasJson) return false;

    for (final constructor in constructors) {
      if (constructor.factoryKeyword != null &&
          constructor.name?.lexeme == 'fromJson') {
        return constructor.body is ExpressionFunctionBody;
      }
    }

    return false;
  }
}

extension on LibraryElement {
  bool get importsJsonSerializable {
    return findAllAvailableTopLevelElements().any((element) {
      return element.name == 'JsonSerializable' &&
          (element.library?.isFromPackage('json_annotation') ?? false);
    });
  }

  bool get importsDiagnosticable {
    return findAllAvailableTopLevelElements().any((element) {
      return element.name == 'DiagnosticableTreeMixin' &&
          (element.library?.isFromPackage('flutter') ?? false);
    });
  }
}

extension on DartObject {
  T decodeField<T>(
    String fieldName, {
    required T Function(DartObject obj) decode,
    required T Function() orElse,
  }) {
    final field = getField(fieldName);
    if (field == null || field.isNull) return orElse();
    return decode(field);
  }
}
