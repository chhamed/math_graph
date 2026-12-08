import 'dart:math' as math;

/// A real function of one variable, `x` by default, parsed from a
/// plain-text formula.
///
/// ```dart
/// final f = MathExpression.parse('2x^2 - 3x + 1');
/// f(2); // 3.0
///
/// final g = MathExpression.parse('a*sin(k x)', parameters: {'a': 2, 'k': 3});
/// final r = MathExpression.parse('1 + cos(θ)', variable: 'theta');
/// ```
///
/// Syntax:
///
/// * numbers, also in scientific notation (`3.08e-30`);
/// * the [variable] and the constants `pi` and `e`;
/// * `+ - * / ^`, where `^` binds tighter than unary minus (`-x^2` is
///   `-(x^2)`) and is right-associative (`2^3^2` is `2^9`);
/// * parentheses and implicit multiplication: `2x`, `3(x + 1)`,
///   `(x + 1)(x - 1)`;
/// * the functions `sqrt`, `cbrt`, `abs`, `exp`, `ln`, `log` (base 10),
///   `log2`, `sin`, `cos`, `tan`, `asin`, `acos`, `atan`, `sinh`, `cosh`,
///   `tanh`, `floor`, `ceil`, `round` and `sign`;
/// * named parameters such as `a`, `k` or `v0`;
/// * the symbols `π`, `θ` (the name `theta`), `√`, `×`, `·`, `÷`, `−` and
///   the superscripts `²` and `³`, so `"x² − 4"` and `"√(9 − x²)"` work as
///   they are written in a textbook.
///
/// Evaluation follows real arithmetic: outside a function's domain the
/// result is NaN (`sqrt(-1)`, `ln(-1)`) and division by zero gives an
/// infinity, so check [double.isFinite] when it matters.
class MathExpression {
  MathExpression._(this.source, this.variable, this._eval);

  /// Parses [source], replacing each name in [parameters] by its value.
  ///
  /// [variable] is the name of the input, such as `t` for a parametric
  /// curve or `theta` for a polar one.
  ///
  /// Throws a [FormatException] that points at the problem when [source]
  /// is not a valid expression.
  factory MathExpression.parse(
    String source, {
    Map<String, num> parameters = const {},
    String variable = 'x',
  }) {
    if (!RegExp(r'^[a-z]+\d*$').hasMatch(variable) ||
        _Parser._functions.containsKey(variable) ||
        variable == 'pi' ||
        variable == 'e') {
      throw ArgumentError.value(variable, 'variable', 'Not a valid name');
    }
    for (final name in parameters.keys) {
      if (!isParameterName(name) || name == variable) {
        throw ArgumentError.value(
          name,
          'parameters',
          'Must be lowercase letters optionally followed by digits, and not '
              'the variable, pi, e or a function name',
        );
      }
    }
    return MathExpression._(
      source,
      variable,
      _Parser(source, parameters, variable).parse(),
    );
  }

  /// Like [MathExpression.parse], but returns null instead of throwing.
  static MathExpression? tryParse(
    String source, {
    Map<String, num> parameters = const {},
    String variable = 'x',
  }) {
    try {
      return MathExpression.parse(
        source,
        parameters: parameters,
        variable: variable,
      );
    } on FormatException {
      return null;
    }
  }

  /// The formula this expression was parsed from.
  final String source;

  /// The name of the input.
  final String variable;

  final double Function(double x) _eval;

  /// The value of the expression when the variable is [x].
  double call(double x) => _eval(x);

  /// The slope of the expression at [x], estimated numerically: NaN where
  /// it has no finite derivative.
  double derivative(double x) => numericDerivative(_eval, x);

  /// Names that cannot be used as parameters: `x`, the constants and the
  /// functions.
  static final Set<String> reservedNames = {
    'x',
    'pi',
    'e',
    ..._Parser._functions.keys,
  };

  /// Whether [name] can be used as a parameter: lowercase letters,
  /// optionally followed by digits (`a`, `k`, `v0`), and not reserved.
  static bool isParameterName(String name) =>
      RegExp(r'^[a-z]+\d*$').hasMatch(name) && !reservedNames.contains(name);

  @override
  String toString() => source;
}

/// The slope of [f] at [x], from a central difference: NaN where [f] has
/// no finite derivative.
double numericDerivative(double Function(double x) f, double x) {
  final h = 1e-5 * (x.abs() > 1 ? x.abs() : 1);
  final slope = (f(x + h) - f(x - h)) / (2 * h);
  return slope.isFinite ? slope : double.nan;
}

typedef _Eval = double Function(double x);

enum _Kind { number, name, op, open, close, end }

class _Token {
  const _Token(this.kind, this.text, this.offset, [this.value = 0]);

  final _Kind kind;
  final String text;
  final int offset;
  final double value;
}

class _Parser {
  _Parser(this.source, this.parameters, this.variable)
      : _tokens = _tokenize(source);

  final String source;
  final Map<String, num> parameters;
  final String variable;
  final List<_Token> _tokens;
  var _index = 0;

  static const _functions = <String, double Function(double)>{
    'sqrt': math.sqrt,
    'cbrt': _cbrt,
    'abs': _abs,
    'exp': math.exp,
    'ln': math.log,
    'log': _log10,
    'log2': _log2,
    'sin': math.sin,
    'cos': math.cos,
    'tan': math.tan,
    'asin': math.asin,
    'acos': math.acos,
    'atan': math.atan,
    'sinh': _sinh,
    'cosh': _cosh,
    'tanh': _tanh,
    'floor': _floor,
    'ceil': _ceil,
    'round': _round,
    'sign': _sign,
  };

  static double _cbrt(double v) =>
      v < 0 ? -math.pow(-v, 1 / 3).toDouble() : math.pow(v, 1 / 3).toDouble();
  static double _abs(double v) => v.abs();
  static double _log10(double v) => math.log(v) / math.ln10;
  static double _log2(double v) => math.log(v) / math.ln2;
  static double _sinh(double v) => (math.exp(v) - math.exp(-v)) / 2;
  static double _cosh(double v) => (math.exp(v) + math.exp(-v)) / 2;
  static double _tanh(double v) {
    if (v > 20) return 1;
    if (v < -20) return -1;
    final a = math.exp(v), b = math.exp(-v);
    return (a - b) / (a + b);
  }

  static double _floor(double v) => v.isFinite ? v.floorToDouble() : v;
  static double _ceil(double v) => v.isFinite ? v.ceilToDouble() : v;
  static double _round(double v) => v.isFinite ? v.roundToDouble() : v;
  static double _sign(double v) => v.isNaN ? v : v.sign;

  // Scientific notation needs digits after the e ("3.1e-30"); a bare e is
  // the constant ("2e" is 2·e).
  static final _number = RegExp(r'(\d+(\.\d*)?|\.\d+)([eE][+-]?\d+)?');
  static final _name = RegExp(r'[a-z]+\d*');

  static const _symbols = {'π': 'pi', 'θ': 'theta', '√': '√'};
  static const _operators = {
    '+': '+',
    '-': '-',
    '−': '-',
    '*': '*',
    '×': '*',
    '·': '*',
    '/': '/',
    '÷': '/',
    '^': '^',
  };
  static const _superscripts = {'²': '2', '³': '3'};

  static List<_Token> _tokenize(String source) {
    final tokens = <_Token>[];
    var i = 0;
    while (i < source.length) {
      final c = source[i];
      if (c.trim().isEmpty) {
        i++;
      } else if (_number.matchAsPrefix(source, i) case final m?) {
        tokens.add(_Token(_Kind.number, m[0]!, i, double.parse(m[0]!)));
        i = m.end;
      } else if (_name.matchAsPrefix(source, i) case final m?) {
        tokens.add(_Token(_Kind.name, m[0]!, i));
        i = m.end;
      } else if (_symbols[c] case final name?) {
        tokens.add(_Token(_Kind.name, name, i));
        i++;
      } else if (_operators[c] case final op?) {
        tokens.add(_Token(_Kind.op, op, i));
        i++;
      } else if (_superscripts[c] case final power?) {
        tokens
          ..add(_Token(_Kind.op, '^', i))
          ..add(_Token(_Kind.number, power, i, double.parse(power)));
        i++;
      } else if (c == '(') {
        tokens.add(_Token(_Kind.open, c, i));
        i++;
      } else if (c == ')') {
        tokens.add(_Token(_Kind.close, c, i));
        i++;
      } else {
        throw FormatException('Unexpected "$c" in "$source"', source, i);
      }
    }
    tokens.add(_Token(_Kind.end, '', source.length));
    return tokens;
  }

  _Token get _peek => _tokens[_index];

  _Token _next() => _tokens[_index++];

  bool _acceptOp(String op) {
    if (_peek.kind == _Kind.op && _peek.text == op) {
      _index++;
      return true;
    }
    return false;
  }

  Never _fail(String message) =>
      throw FormatException('$message in "$source"', source, _peek.offset);

  _Eval parse() {
    if (_peek.kind == _Kind.end) _fail('Empty expression');
    final result = _sum();
    if (_peek.kind != _Kind.end) _fail('Unexpected "${_peek.text}"');
    return result;
  }

  _Eval _sum() {
    var left = _product();
    while (true) {
      if (_acceptOp('+')) {
        final a = left, b = _product();
        left = (x) => a(x) + b(x);
      } else if (_acceptOp('-')) {
        final a = left, b = _product();
        left = (x) => a(x) - b(x);
      } else {
        return left;
      }
    }
  }

  bool get _startsFactor => switch (_peek.kind) {
        _Kind.number || _Kind.name || _Kind.open => true,
        _ => false,
      };

  _Eval _product() {
    var left = _unary();
    while (true) {
      if (_acceptOp('*')) {
        final a = left, b = _unary();
        left = (x) => a(x) * b(x);
      } else if (_acceptOp('/')) {
        final a = left, b = _unary();
        left = (x) => a(x) / b(x);
      } else if (_startsFactor) {
        // Implicit multiplication: 2x, 3(x + 1), (x + 1)(x - 1).
        final a = left, b = _power();
        left = (x) => a(x) * b(x);
      } else {
        return left;
      }
    }
  }

  _Eval _unary() {
    if (_acceptOp('-')) {
      final a = _unary();
      return (x) => -a(x);
    }
    if (_acceptOp('+')) return _unary();
    return _power();
  }

  _Eval _power() {
    final base = _atom();
    if (_acceptOp('^')) {
      final exponent = _unary();
      return (x) => math.pow(base(x), exponent(x)).toDouble();
    }
    return base;
  }

  _Eval _atom() {
    final token = _next();
    switch (token.kind) {
      case _Kind.number:
        final value = token.value;
        return (_) => value;
      case _Kind.open:
        final inner = _sum();
        if (_peek.kind != _Kind.close) _fail('Missing ")"');
        _index++;
        return inner;
      case _Kind.name:
        if (token.text == variable) return (x) => x;
        switch (token.text) {
          case 'pi':
            return (_) => math.pi;
          case 'e':
            return (_) => math.e;
        }
        if (parameters[token.text] case final value?) {
          final v = value.toDouble();
          return (_) => v;
        }
        if (token.text == '√') {
          final argument = _atom();
          return (x) => math.sqrt(argument(x));
        }
        final function = _functions[token.text];
        if (function == null) {
          _index--;
          _fail('Unknown name "${token.text}"');
        }
        if (_peek.kind != _Kind.open) {
          _fail('Expected "(" after ${token.text}');
        }
        final argument = _atom();
        return (x) => function(argument(x));
      case _Kind.op || _Kind.close || _Kind.end:
        _index--;
        _fail(
          token.kind == _Kind.end
              ? 'Unexpected end'
              : 'Unexpected "${token.text}"',
        );
    }
  }
}
