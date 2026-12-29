import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/element/element.dart';

extension AstX on AstNode {
  String? get documentation {
    return switch (this) {
      FormalParameter(:final defaultClause?) => defaultClause.documentation,
      AnnotatedNode(:final documentationComment?) =>
        '${documentationComment.tokens.map((token) => token.lexeme).join('\n')}\n',
      _ => null,
    };
  }
}

extension ClassX on ClassDeclaration {
  bool get hasCustomToString {
    final element = declaredFragment!.element;

    for (final type in [
      element,
      ...element.allSupertypes
          .where((e) => !e.isDartCoreObject)
          .map((e) => e.element),
    ]) {
      for (final method in type.methods) {
        if (method.name == 'toString') {
          return true;
        }
      }
    }

    return false;
  }

  bool get hasSuperEqual => declaredFragment!.element.allSupertypes
      .where((e) => !e.isDartCoreObject)
      .map((e) => e.element)
      .any((e) => e.hasEqual);

  bool get hasCustomEquals => declaredFragment!.element.hasEqual;

  bool get hasSuperHashCode => declaredFragment!.element.allSupertypes
      .where((e) => !e.isDartCoreObject)
      .map((e) => e.element)
      .any((e) => e.hasHashCode);
}

extension InterfaceElementX on InterfaceElement {
  bool get overridesToString =>
      methods.any((e) => e.name == 'toString' && !e.isAbstract);
}

extension on InterfaceElement {
  bool get hasEqual => methods.any(((e) => e.isOperator && e.name == '=='));

  bool get hasHashCode => getters.any((e) => e.name == 'hashCode');
}

extension ConstructorX on ConstructorDeclaration {
  String get fullName {
    final classElement = declaredFragment!.element.enclosingElement;

    var generics = classElement.typeParameters
        .map((e) => '\$${e.name}')
        .join(', ');
    if (generics.isNotEmpty) {
      generics = '<$generics>';
    }

    final className = classElement.enclosingElement.name;

    return name == null ? '$className$generics' : '$className$generics.$name';
  }

  String get escapedName {
    final classElement = declaredFragment!.element.enclosingElement;

    var generics = classElement.typeParameters
        .map((e) => '\$${e.name}')
        .join(', ');
    if (generics.isNotEmpty) {
      generics = '<$generics>';
    }

    final escapedElementName = classElement.name!.replaceAll(r'$', r'\$');
    final escapedConstructorName = name?.lexeme.replaceAll(r'$', r'\$');

    return escapedConstructorName == null
        ? '$escapedElementName$generics'
        : '$escapedElementName$generics.$escapedConstructorName';
  }
}
