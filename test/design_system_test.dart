import 'dart:convert';
import 'dart:io';

import 'package:analyzer/dart/analysis/utilities.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:flutter_test/flutter_test.dart';

const _baselinePath = 'test/fixtures/legacy_design_system.json';

void main() {
  test('Scanner flags raw styling and accepts token-based styling', () {
    final source = parseString(
      content: r'''
void build() {
  final color = Color(0xFF221133);
  final named = Colors.white;
  final transparent = Colors.transparent;
  final radius = BorderRadius.circular(12);
  final padding = EdgeInsets.only(left: 16);
  final style = TextStyle(fontFamily: 'Georgia');
  final themed = TextStyle(fontFamily: Lavendays.serif);
  final themedPadding = EdgeInsets.all(Lavendays.space4);
}
''',
    );
    final visitor = _StyleVisitor();
    source.unit.accept(visitor);
    expect(visitor.violations.map((node) => node.toSource()), [
      'Color(0xFF221133)',
      'Colors.white',
      'BorderRadius.circular(12)',
      'EdgeInsets.only(left: 16)',
      "fontFamily: 'Georgia'",
    ]);
  });

  test('Feature UI uses Lavendays tokens for new styling', () {
    final baselineFile = File(_baselinePath);
    final files =
        Directory('lib/features')
            .listSync(recursive: true)
            .whereType<File>()
            .where((file) => file.path.endsWith('.dart'))
            .toList()
          ..sort((a, b) => a.path.compareTo(b.path));
    final violations = <String, List<String>>{};
    for (final file in files) {
      final parsed = parseString(
        content: file.readAsStringSync(),
        path: file.path,
      );
      final visitor = _StyleVisitor();
      parsed.unit.accept(visitor);
      for (final node in visitor.violations) {
        final path = file.path.replaceAll('\\', '/');
        final expression = node.toSource();
        final fingerprint = '$path | $expression';
        final line = parsed.lineInfo.getLocation(node.offset).lineNumber;
        (violations[fingerprint] ??= []).add('$path:$line: $expression');
      }
    }
    final baseline = (jsonDecode(baselineFile.readAsStringSync()) as Map)
        .cast<String, int>();
    final additions = [
      for (final entry in violations.entries)
        ...entry.value.skip(baseline[entry.key] ?? 0),
    ];
    expect(
      additions,
      isEmpty,
      reason: 'Use Lavendays tokens or shared widgets for these styles.',
    );
  });
}

class _StyleVisitor extends RecursiveAstVisitor<void> {
  final violations = <AstNode>[];

  @override
  void visitPrefixedIdentifier(PrefixedIdentifier node) {
    if (node.prefix.name == 'Colors' && node.identifier.name != 'transparent') {
      violations.add(node);
    }
    super.visitPrefixedIdentifier(node);
  }

  @override
  void visitPropertyAccess(PropertyAccess node) {
    if (node.target?.toSource().split('.').last == 'Colors' &&
        node.propertyName.name != 'transparent') {
      violations.add(node);
    }
    super.visitPropertyAccess(node);
  }

  @override
  void visitNamedExpression(NamedExpression node) {
    if (node.name.label.name == 'fontFamily' &&
        node.expression is StringLiteral) {
      violations.add(node);
    }
    super.visitNamedExpression(node);
  }

  @override
  void visitInstanceCreationExpression(InstanceCreationExpression node) {
    _inspectCall(
      node.constructorName.type.name.lexeme,
      node.argumentList,
      node,
    );
    super.visitInstanceCreationExpression(node);
  }

  @override
  void visitMethodInvocation(MethodInvocation node) {
    final type =
        node.target?.toSource().split('.').last ?? node.methodName.name;
    _inspectCall(type, node.argumentList, node);
    super.visitMethodInvocation(node);
  }

  void _inspectCall(String type, ArgumentList argumentList, AstNode node) {
    final arguments = argumentList.arguments;
    if (type == 'Color' &&
        arguments.isNotEmpty &&
        arguments.first is IntegerLiteral &&
        arguments.first.toSource().toLowerCase().startsWith('0x')) {
      violations.add(node);
    }
    if (const {
      'EdgeInsets',
      'EdgeInsetsDirectional',
      'Radius',
      'BorderRadius',
      'BorderRadiusDirectional',
    }.contains(type)) {
      for (final argument in arguments) {
        final value = argument is NamedExpression
            ? argument.expression
            : argument;
        if (_isNumber(value)) {
          violations.add(node);
          break;
        }
      }
    }
  }

  bool _isNumber(Expression expression) => switch (expression) {
    IntegerLiteral() || DoubleLiteral() => true,
    ParenthesizedExpression(:final expression) => _isNumber(expression),
    PrefixExpression(:final operand) => _isNumber(operand),
    _ => false,
  };
}
