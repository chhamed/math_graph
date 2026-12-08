import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:math_graph/math_graph.dart';

double eval(String source, [double x = 0, Map<String, num> p = const {}]) =>
    MathExpression.parse(source, parameters: p)(x);

void main() {
  group('arithmetic', () {
    test('precedence and parentheses', () {
      expect(eval('1 + 2 * 3'), 7);
      expect(eval('(1 + 2) * 3'), 9);
      expect(eval('10 - 4 - 3'), 3);
      expect(eval('12 / 3 / 2'), 2);
    });

    test('power binds tighter than unary minus and is right-associative', () {
      expect(eval('-x^2', 3), -9);
      expect(eval('2^3^2'), 512);
      expect(eval('2^-1'), 0.5);
    });

    test('implicit multiplication', () {
      expect(eval('2x', 4), 8);
      expect(eval('3(x + 1)', 1), 6);
      expect(eval('(x + 1)(x - 1)', 3), 8);
      expect(eval('2x^2', 3), 18);
      expect(eval('2 pi'), closeTo(2 * math.pi, 1e-12));
    });

    test('numbers, scientific notation and the constant e', () {
      expect(eval('.5 + 1.25'), 1.75);
      expect(eval('3e2'), 300);
      expect(eval('1.5E-3'), closeTo(0.0015, 1e-15));
      expect(eval('2e'), closeTo(2 * math.e, 1e-12));
    });

    test('whitespace is ignored', () {
      expect(eval('  2 *   x ', 5), 10);
    });
  });

  group('functions', () {
    test('evaluate', () {
      expect(eval('sqrt(16)'), 4);
      expect(eval('cbrt(-8)'), closeTo(-2, 1e-12));
      expect(eval('abs(x - 5)', 2), 3);
      expect(eval('ln(e)'), closeTo(1, 1e-12));
      expect(eval('log(1000)'), closeTo(3, 1e-12));
      expect(eval('log2(8)'), closeTo(3, 1e-12));
      expect(eval('sin(pi/2)'), closeTo(1, 1e-12));
      expect(eval('cos(0)'), 1);
      expect(eval('atan(1)'), closeTo(math.pi / 4, 1e-12));
      expect(eval('tanh(100)'), 1);
      expect(eval('cosh(0)'), 1);
      expect(eval('floor(2.7) + ceil(2.1) + round(2.5)'), 2 + 3 + 3);
      expect(eval('sign(-4)'), -1);
    });

    test('nest and combine with powers', () {
      expect(eval('sin(x)^2 + cos(x)^2', 0.7), closeTo(1, 1e-12));
      expect(eval('sqrt(abs(x))', -9), 3);
    });

    test('outside the domain give NaN or infinity', () {
      expect(eval('sqrt(-1)').isNaN, isTrue);
      expect(eval('ln(-1)').isNaN, isTrue);
      expect(eval('1/x', 0).isInfinite, isTrue);
    });
  });

  group('parameters', () {
    test('replace names by values', () {
      expect(eval('a x^2 + b', 2, {'a': 3, 'b': -1}), 11);
      expect(eval('v0 * x', 2, {'v0': 5}), 10);
    });

    test('do not touch function names that contain them', () {
      expect(eval('a + abs(x)', -2, {'a': 1}), 3);
    });

    test('reject reserved or malformed names', () {
      expect(() => MathExpression.parse('x', parameters: {'x': 1}),
          throwsArgumentError);
      expect(() => MathExpression.parse('x', parameters: {'sin': 1}),
          throwsArgumentError);
      expect(() => MathExpression.parse('x', parameters: {'A': 1}),
          throwsArgumentError);
      expect(MathExpression.isParameterName('k2'), isTrue);
    });
  });

  group('errors', () {
    for (final source in [
      '',
      '2 +',
      '(x + 1',
      'x)',
      'foo(x)',
      'sin x',
      '2 # 3',
      '*3',
    ]) {
      test('"$source" throws a FormatException', () {
        expect(() => MathExpression.parse(source), throwsFormatException);
        expect(MathExpression.tryParse(source), isNull);
      });
    }

    test('point at the problem', () {
      try {
        MathExpression.parse('2 + #');
        fail('should throw');
      } on FormatException catch (e) {
        expect(e.offset, 4);
      }
    });
  });

  test('keeps its source', () {
    expect(MathExpression.parse('x^2').toString(), 'x^2');
  });

  group('symbols', () {
    double eval(String source, double x) => MathExpression.parse(source)(x);

    test('superscripts, Unicode minus and times', () {
      expect(eval('x² − 4', 3), 5);
      expect(eval('2x³', 2), 16);
      expect(eval('3 × 4 · x ÷ 2', 1), 6);
    });

    test('π and √', () {
      expect(eval('π', 0), closeTo(3.14159265, 1e-8));
      expect(eval('√(9 − x²)', 0), 3);
      expect(eval('√x', 16), 4);
      expect(eval('2√x', 9), 6);
    });
  });

  group('variable', () {
    test('another name replaces x', () {
      final f = MathExpression.parse('2t + 1', variable: 't');
      expect(f(3), 7);
      expect(f.variable, 't');
      expect(() => MathExpression.parse('x', variable: 't'),
          throwsFormatException);
    });

    test('θ is theta', () {
      final r = MathExpression.parse('1 + cos(θ)', variable: 'theta');
      expect(r(0), 2);
      expect(MathExpression.parse('2theta', variable: 'theta')(1), 2);
    });

    test('rejects invalid names and clashes', () {
      expect(() => MathExpression.parse('1', variable: 'sin'),
          throwsArgumentError);
      expect(
          () => MathExpression.parse('1', variable: 'T'), throwsArgumentError);
      expect(
        () => MathExpression.parse('t', variable: 't', parameters: {'t': 1}),
        throwsArgumentError,
      );
    });
  });

  test('derivative', () {
    final f = MathExpression.parse('x^3');
    expect(f.derivative(2), closeTo(12, 1e-4));
    expect(MathExpression.parse('sqrt(x)').derivative(-1), isNaN);
  });
}
