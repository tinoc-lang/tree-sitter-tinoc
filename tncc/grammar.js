/// <reference types="tree-sitter-cli/dsl" />
// @ts-check

/**
 * @param {RuleOrLiteral} rule
 */
function commaSep1(rule) {
  return seq(rule, repeat(seq(',', rule)));
}

export default grammar({
  name: 'tncc',

  extras: $ => [
    /\s/,
    $.line_comment,
    $.block_comment,
  ],

  rules: {
    document: $ => optional($._value),

    // Comments: // line and /* block */
    line_comment: _ => token(seq('//', /[^\n]*/)),

    block_comment: _ => token(seq(
      '/*',
      /[^*]*\*+([^/*][^*]*\*+)*/,
      '/',
    )),

    _value: $ => choice(
      $.object,
      $.array,
      $.string,
      $.float,
      $.integer,
      $.boolean,
      $.null,
    ),

    // Objects: { key: val, "quoted-key": val, }
    object: $ => seq(
      '{',
      optional(seq(
        commaSep1($.pair),
        optional(','),
      )),
      '}',
    ),

    pair: $ => seq(
      field('key', choice($.identifier, $.string)),
      ':',
      field('value', $._value),
    ),

    // Arrays: [ val, val, ]
    array: $ => seq(
      '[',
      optional(seq(
        commaSep1($._value),
        optional(','),
      )),
      ']',
    ),

    // Strings with standard JSON escape sequences (matches src/tncc.c)
    string: $ => seq(
      '"',
      repeat(choice(
        $.escape_sequence,
        token.immediate(prec(1, /[^"\\\r\n]+/)),
      )),
      '"',
    ),

    escape_sequence: _ => token.immediate(seq(
      '\\',
      choice(
        /["\\/bfnrt]/,
        /u[0-9a-fA-F]{4}/,
      ),
    )),

    // Numbers (matches src/tncc.c: optional '-', 0x/0b/0o/decimal with '_' separators, floats with exp)
    integer: _ => token(choice(
      /-?0[xX][0-9a-fA-F][0-9a-fA-F_]*/,
      /-?0[bB][01][01_]*/,
      /-?0[oO][0-7][0-7_]*/,
      /-?[0-9][0-9_]*/,
    )),

    float: _ => token(choice(
      /-?[0-9][0-9_]*\.([0-9][0-9_]*)?([eE][+-]?[0-9][0-9_]*)?/,
      /-?[0-9][0-9_]*[eE][+-]?[0-9][0-9_]*/,
    )),

    boolean: _ => choice('true', 'false'),

    null: _ => 'null',

    identifier: _ => /[a-zA-Z_][a-zA-Z0-9_]*/,
  },
});
