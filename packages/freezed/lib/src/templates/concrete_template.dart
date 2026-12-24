import 'package:analyzer/dart/analysis/features.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/element/element.dart';
import 'package:analyzer_buffer/analyzer_buffer.dart';
import 'package:collection/collection.dart';
import 'package:freezed/src/freezed_generator.dart';
import 'package:freezed/src/models.dart';
import 'package:freezed/src/templates/properties.dart';
import 'package:freezed/src/tools/type.dart';
import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:source_gen/source_gen.dart';

import 'copy_with.dart';
import 'parameter_template.dart';
import 'prototypes.dart';

class Concrete {
  Concrete({
    required this.constructor,
    required this.data,
    required this.globalData,
    required this.commonProperties,
    required this.copyWith,
  });

  final ConstructorDetails constructor;
  final List<Property> commonProperties;
  final Class data;
  final Library globalData;
  final CopyWith? copyWith;

  late final bool _hasUnionKeyProperty =
      (data.options.toJson || data.options.fromJson) &&
      data.constructors.length > 1 &&
      constructor.properties.every(
        (e) => e.name != data.options.annotation.unionKey,
      );

  @override
  String toString() {
    if (!constructor.isSynthetic) return '';

    final jsonSerializable = _jsonSerializable();

    return '''
/// @nodoc
$jsonSerializable
${constructor.decorators.join('\n')}
${_classModifier}class ${constructor.redirectedName}${data.genericsDefinitionTemplate} $_concreteSuper {
  $_concreteConstructor
  $_concreteFromJsonConstructor

$_properties

${copyWith?.copyWithGetter(needsCast: false) ?? ''}
${methods(data, globalData, properties: constructor.properties, name: constructor.redirectedName, escapedName: constructor.escapedName, source: Source.syntheticClass)}
}

${copyWith?.interface ?? ''}
${copyWith?.concreteImpl(constructor.parameters) ?? ''}
''';
  }

  // Dart requires subtypes of base/final types to be base, final or sealed.
  String get _classModifier {
    if (!data.library.featureSet.isEnabled(Feature.class_modifiers)) return '';

    final hasBaseOrFinalSupertype =
        data.isBaseOrFinal ||
        constructor.withDecorators.any((e) => e.element.isBaseOrFinal) ||
        constructor.implementsDecorators.any((e) => e.element.isBaseOrFinal);

    return hasBaseOrFinalSupertype ? 'final ' : '';
  }

  String _jsonSerializable() {
    var jsonSerializable = '';
    if (!constructor.hasJsonSerializable) {
      if (data.options.fromJson || data.options.toJson) {
        final params = [
          if (data.options.toJson == false) 'createToJson: false',
          if (data.options.fromJson == false) 'createFactory: false',
          if (data.genericsParameterTemplate.typeParameters.isNotEmpty &&
              data.options.genericArgumentFactories == true)
            'genericArgumentFactories: true',
        ].join(',');

        jsonSerializable = '@JsonSerializable($params)';
      }
    }
    return jsonSerializable;
  }

  String get _concreteConstructor {
    final superParameters = <String>{};

    var parameters = constructor.parameters.mapParameters2((
      p, {
      required isNamed,
      required isRequired,
      required index,
    }) {
      if (data.options.asUnmodifiableCollections &&
          (p.type.isDartCoreList ||
              p.type.isDartCoreMap ||
              p.type.isDartCoreSet)) {
        return (
          Parameter.fromParameter(p),
          isNamed: isNamed,
          isRequired: isRequired,
        );
      }

      final correspondingProperty = constructor.properties
          .where((element) => element.name == p.name)
          .firstOrNull;
      if (correspondingProperty != null && correspondingProperty.isSynthetic) {
        return (
          LocalParameter.fromParameter(p),
          isNamed: isNamed,
          isRequired: isRequired,
        );
      }

      final superCall = data.superCall;

      // Attempt to use super.field when possible.
      // For now, we only do so for named parameters as positional parameters
      // are trickier.
      if (superCall != null &&
          isNamed &&
          superCall.positional.contains(p.name)) {
        superParameters.add(p.name);
        return (
          SuperParameter.fromParameter(p),
          isNamed: isNamed,
          isRequired: isRequired,
        );
      }

      return (
        Parameter.fromParameter(p),
        isNamed: isNamed,
        isRequired: isRequired,
      );
    });

    final superConstructor = _superConstructor(superParameters);

    final trailingStrings = <String>[
      if (constructor.asserts.isNotEmpty)
        ...constructor.asserts.map((a) => a.toString()),
      if (data.options.asUnmodifiableCollections)
        ...constructor.properties
            .where((e) => e.isSynthetic)
            .where(
              (e) =>
                  e.type.isDartCoreList ||
                  e.type.isDartCoreMap ||
                  e.type.isDartCoreSet,
            )
            .map((e) => '_${e.name} = ${e.name}'),
      if (_hasUnionKeyProperty)
        "\$type = \$type ?? '${constructor.unionValue}'",
      if (superConstructor.isNotEmpty) superConstructor,
    ];

    if (_hasUnionKeyProperty) {
      final typeProperty = Parameter(
        type: data.library.typeSystem.leastUpperBound(
          data.library.typeProvider.stringType,
          data.library.typeProvider.nullType,
        ),
        typeDisplayString: 'String?',
        name: '\$type',
        isFinal: true,
        defaultValueSource: null,
        isRequired: false,
        decorators: [],
        doc: '',
        showDefaultValue: false,
        parameterElement: null,
        isSynthetic: true,
      );

      parameters = ParametersTemplate(
        parameters.requiredPositionalParameters,
        optionalPositionalParameters: [
          ...parameters.optionalPositionalParameters,
          if (parameters.optionalPositionalParameters.isNotEmpty) typeProperty,
        ],
        namedParameters: [
          ...parameters.namedParameters,
          if (parameters.optionalPositionalParameters.isEmpty) typeProperty,
        ],
      );
    }

    var trailing = '';
    if (trailingStrings.isNotEmpty) {
      trailing = ': ${trailingStrings.join(',')}';
    }

    return '$_isConst ${constructor.redirectedName}($parameters)$trailing;';
  }

  String _superConstructor(Iterable<String> alreadySet) {
    final superCall = data.superCall;
    if (superCall == null) return '';

    final params = [
      for (final p in superCall.positional)
        if (!alreadySet.contains(p)) p,
      for (final p in superCall.named)
        if (constructor.parameters.allParameters.any(
              (element) => element.name == p,
            ) &&
            !alreadySet.contains(p))
          '$p: $p',
    ].join(', ');

    final name = superCall.name;
    final superCtorName = name == null || name.isEmpty ? '' : '.$name';
    return 'super$superCtorName($params)';
  }

  String get _concreteSuper {
    final interfaces = <String, List<String>>{
      if (data.superCall != null)
        'extends': ['${data.name}${data.genericsParameterTemplate}'],
      'with': [
        if (globalData.hasDiagnostics && data.options.asString)
          'DiagnosticableTreeMixin',
        ...constructor.withDecorators.map((e) => e.type),
      ],
      'implements': [
        if (data.superCall == null)
          '${data.name}${data.genericsParameterTemplate}',
        ...constructor.implementsDecorators.map((e) => e.type),
      ],
    };

    return interfaces.entries
        .where((e) => e.value.isNotEmpty)
        .map((e) => '${e.key} ${e.value.join(', ')}')
        .join(' ');
  }

  String get _properties {
    final classProperties = constructor.properties
        .where((e) => e.isSynthetic)
        .expand((p) {
          final annotatedProperty = p.copyWith(
            decorators: [
              if (commonProperties.any((element) => element.name == p.name))
                '@override',
              if (p.defaultValueSource != null && !p.hasJsonKey) '@JsonKey()',
              ...p.decorators,
            ],
          );

          if (data.options.asUnmodifiableCollections) {
            String? viewType;

            if (p.type.isDartCoreList) {
              viewType = 'EqualUnmodifiableListView';
            } else if (p.type.isDartCoreMap) {
              viewType = 'EqualUnmodifiableMapView';
            } else if (p.type.isDartCoreSet) {
              viewType = 'EqualUnmodifiableSetView';
            }

            if (viewType != null) {
              // If the collection is already unmodifiable, we don't want to wrap
              // it in an unmodifiable view again.
              final isAlreadyUnmodifiableCheck =
                  'if (_${p.name} is $viewType) return _${p.name};';

              return [
                p.copyWith(name: '_${p.name}', decorators: const []),
                if (p.type.isNullable)
                  annotatedProperty.asGetter(''' {
  final value = _${p.name};
  if (value == null) return null;
  $isAlreadyUnmodifiableCheck
  // ignore: implicit_dynamic_type
  return $viewType(value);
}
''')
                else
                  annotatedProperty.asGetter(''' {
  $isAlreadyUnmodifiableCheck
  // ignore: implicit_dynamic_type
  return $viewType(_${p.name});
}
'''),
              ];
            }
          }

          return [annotatedProperty];
        });

    if (_hasUnionKeyProperty) {
      return '''
${classProperties.join('\n')}

@JsonKey(name: '${data.options.annotation.unionKey}')
final String \$type;
''';
    }

    return classProperties.join('\n');
  }

  String get _isConst {
    return constructor.isConst ? 'const' : '';
  }

  String get _fromJsonArgs => fromJsonArguments(
    data.genericsParameterTemplate,
    data.options.genericArgumentFactories,
  );

  String get _fromJsonParams => fromJsonParameters(
    data.genericsParameterTemplate,
    data.options.genericArgumentFactories,
  );

  String get _concreteFromJsonConstructor {
    if (!data.options.fromJson) return '';
    return 'factory ${constructor.redirectedName}.fromJson(Map<String, dynamic> json$_fromJsonParams)'
        ' => _\$${constructor.redirectedName.public}FromJson(json$_fromJsonArgs);';
  }
}

enum Source { mixin, syntheticClass }

String methods(
  Class data,
  Library globalData, {
  required List<Property> properties,
  required String name,
  required String escapedName,
  required Source source,
}) {
  return '''
${toJson(data, name: name, source: source)}
${debugFillProperties(data, globalData, properties, escapedClassName: escapedName, source: source)}
${operatorEqualMethod(data, properties, className: name, source: source)}
${hashCodeMethod(data, properties, source: source)}
${toStringMethod(data, globalData, escapedClassName: escapedName, properties: properties, source: source)}
''';
}

String toJson(Class data, {required String name, required Source source}) {
  if (!data.options.toJson) return '';

  switch ((source, data.constructors)) {
    // Manual classes have no toJson generated.
    // This is due to the inability for parts to add `@JsonSerializable`
    // on behalf of the user.
    case (Source.mixin, []):
      return '';
    case (Source.mixin, [_, ...]):
      final _toJsonParams = toJsonParameters(
        data.genericsParameterTemplate,
        data.options.genericArgumentFactories,
      );

      return '''
  /// Serializes this ${data.name} to a JSON map.
  Map<String, dynamic> toJson($_toJsonParams);
''';
    case _:
      final _toJsonParams = toJsonParameters(
        data.genericsParameterTemplate,
        data.options.genericArgumentFactories,
      );

      final _toJsonArgs = toJsonArguments(
        data.genericsParameterTemplate,
        data.options.genericArgumentFactories,
      );

      return '''
@override
Map<String, dynamic> toJson($_toJsonParams) {
  return _\$${name.public}ToJson${data.genericsParameterTemplate}(this, $_toJsonArgs);
}''';
  }
}

String _thisDeclaration(Class data, List<Property> properties, Source source) {
  if (source == Source.mixin && properties.isNotEmpty) {
    return 'final _this = this as ${data.name}${data.genericsParameterTemplate};\n';
  }
  return '';
}

String debugFillProperties(
  Class data,
  Library globalData,
  List<Property> properties, {
  required String escapedClassName,
  required Source source,
}) {
  if (!globalData.hasDiagnostics || !data.options.asString) return '';

  final thisDeclaration = _thisDeclaration(data, properties, source);

  final diagnostics = [
    for (final e in properties)
      "..add(DiagnosticsProperty('${e.name}', ${source == Source.mixin ? '_this.' : ''}${e.name}))",
  ].join();

  return '''
@override
void debugFillProperties(DiagnosticPropertiesBuilder properties) {
  $thisDeclaration  properties
    ..add(DiagnosticsProperty('type', '$escapedClassName'))
    $diagnostics;
}
''';
}

String toStringMethod(
  Class data,
  Library globalData, {
  required String escapedClassName,
  required List<Property> properties,
  required Source source,
}) {
  if (!data.options.asString) return '';

  final parameters = globalData.hasDiagnostics
      ? '{ DiagnosticLevel minLevel = DiagnosticLevel.info }'
      : '';

  final thisDeclaration = _thisDeclaration(data, properties, source);

  final propertiesDisplayString = [
    for (final p in properties)
      '${p.name.replaceAll(r'$', r'\$')}: ${source == Source.mixin ? '\${_this.${p.name}}' : wrapClassField(p.name)}',
  ];

  return '''
@override
String toString($parameters) {
  $thisDeclaration  return '$escapedClassName(${propertiesDisplayString.join(', ')})';
}
''';
}

String operatorEqualMethod(
  Class data,
  List<Property> properties, {
  required String className,
  required Source source,
}) {
  if (!data.options.equal) return '';

  final thisDeclaration = _thisDeclaration(data, properties, source);

  final comparisons = [
    'other.runtimeType == runtimeType',
    'other is $className${data.genericsParameterTemplate}',
    if (data.hasSuperEqual) 'super == other',
    ...properties.map((p) {
      var name = p.name;

      if (data.options.asUnmodifiableCollections &&
          source == Source.syntheticClass &&
          p.isSynthetic &&
          p.type.isPossiblyDartCollection &&
          (p.type.isDartCoreList ||
              p.type.isDartCoreMap ||
              p.type.isDartCoreSet)) {
        name = '_$name';
      }

      final target = source == Source.mixin
          ? '_this.'
          : (p.name == 'other' ? 'this.' : '');

      if (p.type.isPossiblyDartCollection) {
        // no need to check `identical` as `DeepCollectionEquality` already does it
        return 'const DeepCollectionEquality().equals(other.${p.name}, $target$name)';
      }
      return '(identical(other.${p.name}, $target$name) || other.${p.name} == $target$name)';
    }),
  ];

  return '''
@override
bool operator ==(Object other) {
  $thisDeclaration  return identical(this, other) || (${comparisons.join('&&')});
}
''';
}

String hashCodeMethod(
  Class data,
  List<Property> properties, {
  required Source source,
}) {
  if (!data.options.equal) return '';

  final jsonKey = data.options.fromJson || data.options.toJson
      ? '@JsonKey(includeFromJson: false, includeToJson: false)'
      : '';

  final thisDeclaration = _thisDeclaration(data, properties, source);

  final hashedProperties = [
    'runtimeType',
    if (data.hasSuperHashCode) 'super.hashCode',
    for (final property in properties)
      if (property.type.isPossiblyDartCollection)
        if (data.options.asUnmodifiableCollections &&
            source == Source.syntheticClass &&
            property.isSynthetic &&
            (property.type.isDartCoreList ||
                property.type.isDartCoreMap ||
                property.type.isDartCoreSet))
          'const DeepCollectionEquality().hash(_${property.name})'
        else if (source == Source.mixin)
          'const DeepCollectionEquality().hash(_this.${property.name})'
        else
          'const DeepCollectionEquality().hash(${property.name})'
      else if (source == Source.mixin)
        '_this.${property.name}'
      else
        property.name,
  ];

  if (hashedProperties.length == 1) {
    return '''
$jsonKey
@override
int get hashCode => ${hashedProperties.first}.hashCode;
''';
  }
  if (hashedProperties.length >= 20) {
    return '''
$jsonKey
@override
int get hashCode {
  $thisDeclaration  return Object.hashAll([${hashedProperties.join(',')}]);
}
''';
  }

  return '''
$jsonKey
@override
int get hashCode {
  $thisDeclaration  return Object.hash(${hashedProperties.join(',')});
}
''';
}

extension DefaultValue on FormalParameterElement {
  /// Returns the sources of the default value associated with a `@Default`,
  /// or `null` if no `@Default` are specified.
  String? get defaultValue {
    const matcher = TypeChecker.typeNamed(
      Default,
      inPackage: 'freezed_annotation',
    );

    for (final meta in metadata.annotations) {
      final obj = meta.computeConstantValue()!;
      if (matcher.isExactlyType(obj.type!)) {
        final source = meta.toSource();
        final res = source.substring('@Default('.length, source.length - 1);

        var needsConstModifier =
            !baseElement.type.isDartCoreString &&
            !res.trimLeft().startsWith('const') &&
            (res.contains('(') || res.contains('[') || res.contains('{'));

        if (needsConstModifier) {
          return 'const $res';
        } else {
          return res;
        }
      }
    }
    return null;
  }

  bool get hasJsonKey {
    return const TypeChecker.typeNamed(
      JsonKey,
      inPackage: 'json_annotation',
    ).hasAnnotationOf(this);
  }
}

String parseTypeSource(FormalParameter p) {
  try {
    return p.declaredFragment!.element.type.toCode();
  } on InvalidTypeException {
    switch (p) {
      case FormalParameter(:final type?):
        return type.toSource();
      case _:
        return p.declaredFragment!.element.type.getDisplayString();
    }
  }
}
