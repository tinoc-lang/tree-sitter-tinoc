/// <reference types="tree-sitter-cli/dsl" />
// @ts-check

const PREC = {
  catch: 1,
  log_or: 2,
  log_and: 3,
  equality: 4,
  relational: 5,
  bit_or: 6,
  bit_xor: 7,
  bit_and: 8,
  shift: 9,
  add: 10,
  mul: 11,
  unary: 12,
  postfix: 13,
};

/**
 * @param {RuleOrLiteral} rule
 */
function commaSep1(rule) {
  return seq(rule, repeat(seq(',', rule)));
}

export default grammar({
  name: 'tinoc',

  externals: $ => [
    $.block_comment,
  ],

  extras: $ => [
    /\s/,
    $.module_doc_comment,
    $.doc_comment,
    $.line_comment,
    $.block_comment,
  ],

  word: $ => $.identifier,

  conflicts: $ => [
    [$.qualified_type, $.primary_expression],
    [$.type_identifier, $.primary_expression],
    [$.generic_type_parameter, $.generic_value],
    [$.proc_declaration, $.type_identifier],
  ],

  rules: {
    source_file: $ => repeat($._top_level_item),

    // ------------------------------------------------------------------------
    // Comments
    // ------------------------------------------------------------------------
    module_doc_comment: _ => token(/\/\/!([^!\n][^\n]*)?/),

    doc_comment: _ => token(/\/\/\/([^\/\n][^\n]*)?/),

    line_comment: _ => token(choice(
      /\/\/\/[\/]+[^\n]*/,
      /\/\/!![^\n]*/,
      /\/\/[^\/!\n][^\n]*/,
      '//',
    )),


    // ------------------------------------------------------------------------
    // Top-level items
    // ------------------------------------------------------------------------
    _top_level_item: $ => choice(
      $.import_declaration,
      $.extern_import_declaration,
      $.extern_block,
      $.proc_declaration,
      $.struct_declaration,
      $.union_declaration,
      $.enum_declaration,
      $.type_alias,
      alias($._global_var_declaration, $.var_declaration),
    ),

    visibility: _ => choice('pub', 'pkg'),

    // Tags: #link "m", #cname "fopen", #c_struct, #align 16, #export, #test "name"
    tag: $ => seq(
      '#',
      field('name', $.identifier),
      optional(field('argument', choice($.string_literal, $.integer_literal))),
    ),

    // Generics: ($T, $U = i32, $N: usize = 64)
    generic_parameter_list: $ => seq(
      '(',
      optional(seq(
        commaSep1($.generic_parameter),
        optional(','),
      )),
      ')',
    ),

    generic_parameter: $ => choice(
      seq(
        '$',
        field('name', $.identifier),
        ':',
        field('type', $._type),
        optional(seq('=', field('default', $._expression))),
      ),
      seq(
        '$',
        field('name', $.identifier),
        optional(seq('=', field('default', $._type))),
      ),
    ),

    proc_generic_parameter: $ => choice(
      seq(
        '$',
        field('name', $.identifier),
        ':',
        field('type', $._type),
      ),
      seq(
        '$',
        field('name', $.identifier),
      ),
    ),

    where_clause: $ => seq(
      'where',
      commaSep1($._expression),
    ),

    // Imports:
    //   import std.io;
    //   import pkg;
    //   import pkg.foo.bar;
    //   import ..shared.config;
    //   import math.matrix as mat;
    //   import math.vec : self, Vec2, dot_vec as dot;
    //   import std.io : self as stdio, println;
    //   import math.constants.*;
    //   import std { mem; fmt as f; time : Instant, now; bits.*; }
    //   import pkg { foo; bar as b; }
    //   import . { a; b as bb; c : sym; d.*; }
    //   import .. { a; b; }
    //   import ... { a; }
    import_declaration: $ => seq(
      optional($.visibility),
      'import',
      choice(
        seq(
          field('path', choice($.import_path, $._relative_import_prefix)),
          $.import_group,
          optional(';'),
        ),
        seq(
          field('path', $.import_path),
          optional($._import_tail),
          ';',
        ),
      ),
    ),

    _relative_import_prefix: _ => repeat1(choice('.', '..', '...')),

    import_path: $ => choice(
      seq(
        'pkg',
        repeat(seq('.', $.identifier)),
      ),
      seq(
        optional($._relative_import_prefix),
        $.identifier,
        repeat(seq('.', $.identifier)),
      ),
    ),

    _import_tail: $ => choice(
      seq('as', field('alias', $.identifier)),
      seq(':', field('symbols', $.import_symbol_list)),
      field('wildcard', '.*'),
    ),

    import_symbol_list: $ => seq(
      commaSep1($.import_symbol),
      optional(','),
    ),

    import_symbol: $ => seq(
      field('name', $.identifier),
      optional(seq('as', field('alias', $.identifier))),
    ),

    import_group: $ => seq(
      '{',
      repeat($.import_group_item),
      '}',
    ),

    dotted_ident_path: $ => seq(
      $.identifier,
      repeat(seq('.', $.identifier)),
    ),

    import_group_item: $ => seq(
      field('path', alias($.dotted_ident_path, $.import_path)),
      optional($._import_tail),
      ';',
    ),

    // extern import c { <errno.h>; <stdlib.h>; }
    extern_import_declaration: $ => seq(
      repeat($.tag),
      optional($.visibility),
      'extern',
      'import',
      field('namespace', $.identifier),
      '{',
      repeat(seq(
        field('header', choice($.system_header, $.string_literal)),
        ';',
      )),
      '}',
    ),

    // #link "c" extern <stdio.h> { ... }
    extern_block: $ => seq(
      repeat($.tag),
      optional($.visibility),
      'extern',
      field('header', choice($.system_header, $.string_literal)),
      '{',
      repeat($._extern_item),
      '}',
    ),

    system_header: _ => token(seq('<', /[^>\n]+/, '>')),

    _extern_item: $ => choice(
      $.proc_declaration,
      $.struct_declaration,
      $.union_declaration,
      alias($._extern_var_declaration, $.var_declaration),
    ),

    _extern_var_declaration: $ => seq(
      repeat($.tag),
      field('kind', choice('mut', 'const')),
      field('name', $.identifier),
      ':',
      field('type', $._type),
      ';',
    ),

    // Receiver parameter: (v: Vec2), (v: &mut Vec2), (s: &FixedStack($T, $N))
    receiver_parameter: $ => seq(
      '(',
      field('name', $.identifier),
      ':',
      field('type', $._type),
      ')',
    ),

    // Free proc:          proc foo(a: i32, $T): $T { ... }
    // Receiver proc:      proc (v: &mut Vec2) scale(s: f32): void { ... }
    // Associated proc:    proc Vec2.new(x: f32, y: f32): Vec2 { ... }
    // Generic assoc proc: proc FixedStack($T, $N: usize).init(): FixedStack($T, $N) where $N > 0 { ... }
    proc_declaration: $ => seq(
      repeat($.tag),
      optional($.visibility),
      optional('extern'),
      'proc',
      choice(
        seq(
          field('receiver', $.receiver_parameter),
          field('name', $.identifier),
        ),
        seq(
          field('owner', $.type_identifier),
          optional(field('owner_generic_parameters', $.generic_parameter_list)),
          '.',
          field('name', $.identifier),
        ),
        field('name', $.identifier),
      ),
      field('parameters', $.parameter_list),
      optional(seq(':', field('return_type', $._type))),
      optional(field('where', $.where_clause)),
      choice(
        field('body', $.block),
        ';',
      ),
    ),

    parameter_list: $ => seq(
      '(',
      optional(choice(
        $.variadic_parameter,
        seq(
          commaSep1(choice(alias($.proc_generic_parameter, $.generic_parameter), $.parameter, $.variadic_pack_parameter)),
          optional(choice(
            seq(',', $.variadic_parameter),
            ',',
          )),
        ),
      )),
      ')',
    ),

    parameter: $ => seq(
      field('name', $.identifier),
      ':',
      field('type', $._type),
    ),

    variadic_pack_parameter: $ => seq(
      field('name', $.identifier),
      ':',
      '...',
      field('type', $.generic_type_parameter),
    ),

    variadic_parameter: _ => '...',

    // struct Vec($T) { ... }  or  struct FILE;
    struct_declaration: $ => seq(
      repeat($.tag),
      optional($.visibility),
      'struct',
      field('name', $.identifier),
      choice(
        seq(
          optional(field('generic_parameters', $.generic_parameter_list)),
          optional(field('where', $.where_clause)),
          '{',
          repeat($.field_declaration),
          '}',
        ),
        ';',
      ),
    ),

    union_declaration: $ => seq(
      repeat($.tag),
      optional($.visibility),
      'union',
      field('name', $.identifier),
      optional(field('generic_parameters', $.generic_parameter_list)),
      optional(field('where', $.where_clause)),
      '{',
      repeat($.field_declaration),
      '}',
    ),

    field_declaration: $ => seq(
      optional($.visibility),
      field('name', $.identifier),
      ':',
      field('type', $._type),
      ';',
    ),

    enum_declaration: $ => seq(
      repeat($.tag),
      optional($.visibility),
      'enum',
      field('name', $.identifier),
      optional(field('generic_parameters', $.generic_parameter_list)),
      optional(seq(':', field('backing_type', choice('error', $._type)))),
      optional(field('where', $.where_clause)),
      '{',
      optional(seq(
        commaSep1($.enum_variant),
        optional(','),
      )),
      '}',
    ),

    enum_variant: $ => seq(
      field('name', $.identifier),
      optional(seq('=', field('value', $._expression))),
    ),

    type_alias: $ => seq(
      repeat($.tag),
      optional($.visibility),
      'type',
      field('name', $.identifier),
      optional(field('generic_parameters', $.generic_parameter_list)),
      optional(field('where', $.where_clause)),
      '=',
      field('type', $._type),
      ';',
    ),

    _global_var_declaration: $ => choice(
      seq(
        repeat($.tag),
        optional($.visibility),
        'extern',
        field('kind', choice('mut', 'const')),
        field('name', $.identifier),
        ':',
        field('type', $._type),
        ';',
      ),
      seq(
        repeat($.tag),
        optional($.visibility),
        field('kind', 'const'),
        field('name', $.identifier),
        optional(field('generic_parameters', $.generic_parameter_list)),
        optional(seq(':', field('type', $._type))),
        field('operator', choice('=', '.=')),
        field('value', $._expression),
        ';',
      ),
      seq(
        repeat($.tag),
        optional($.visibility),
        field('kind', 'mut'),
        field('name', $.identifier),
        optional(seq(':', field('type', $._type))),
        optional(seq(
          field('operator', choice('=', '.=')),
          field('value', $._expression),
        )),
        ';',
      ),
    ),

    var_declaration: $ => seq(
      repeat($.tag),
      field('kind', choice('let', 'mut', 'const')),
      field('name', $.identifier),
      optional(field('generic_parameters', $.generic_parameter_list)),
      optional(seq(':', field('type', $._type))),
      field('operator', choice('=', '.=')),
      field('value', $._expression),
      ';',
    ),

    // ------------------------------------------------------------------------
    // Types
    // ------------------------------------------------------------------------
    _type: $ => choice(
      $.error_union_type,
      $.primitive_type,
      $.generic_type_parameter,
      $.generic_type,
      $.pointer_type,
      $.reference_type,
      $.slice_type,
      $.multi_pointer_type,
      $.array_type,
      $.proc_type,
      $.qualified_type,
      $.type_identifier,
    ),

    error_union_type: $ => prec.right(seq(
      field('error', choice($.generic_type_parameter, $.generic_type, $.qualified_type, $.type_identifier)),
      '!',
      field('ok', $._type),
    )),

    primitive_type: _ => choice(
      'i8', 'i16', 'i32', 'i64', 'isize',
      'u8', 'u16', 'u32', 'u64', 'usize',
      'f32', 'f64',
      'bool', 'char', 'void', 'str', 'c_str', 'va_list',
      'c_int', 'c_uint', 'c_short', 'c_ushort',
      'c_long', 'c_ulong',
      'c_char',
    ),

    generic_type_parameter: $ => seq('$', field('name', $.identifier)),

    generic_type: $ => seq(
      field('type', choice($.qualified_type, $.type_identifier)),
      field('arguments', $.type_argument_list),
    ),

    type_argument_list: $ => seq(
      '(',
      optional(seq(
        commaSep1(choice($._type, $._expression)),
        optional(','),
      )),
      ')',
    ),

    pointer_type: $ => seq('*', optional('mut'), field('element', $._type)),
    reference_type: $ => seq('&', optional('mut'), field('element', $._type)),
    slice_type: $ => prec(1, seq('[', ']', optional('mut'), field('element', $._type))),
    multi_pointer_type: $ => seq('[', '*', ']', optional('mut'), field('element', $._type)),
    array_type: $ => prec(1, seq('[', field('size', $._expression), ']', field('element', $._type))),

    proc_type: $ => seq(
      'proc',
      '(',
      optional(choice(
        $.variadic_parameter,
        seq(
          commaSep1(choice($.parameter, $._type)),
          optional(seq(',', $.variadic_parameter)),
        ),
      )),
      ')',
      optional(seq(':', field('return_type', $._type))),
    ),

    qualified_type: $ => seq(
      field('module', $.identifier),
      repeat1(seq('.', field('name', $.identifier))),
    ),

    type_identifier: $ => $.identifier,

    // ------------------------------------------------------------------------
    // Statements
    // ------------------------------------------------------------------------
    block: $ => seq('{', repeat($._statement), '}'),

    _statement: $ => choice(
      $.block,
      $.var_declaration,
      $.if_statement,
      $.when_statement,
      $.when_for_statement,
      $.while_statement,
      $.loop_statement,
      $.for_statement,
      $.switch_statement,
      $.defer_statement,
      $.errdefer_statement,
      $.return_statement,
      $.break_statement,
      $.continue_statement,
      $.assignment_statement,
      $.expression_statement,
    ),

    if_statement: $ => prec.right(seq(
      'if',
      field('condition', $._expression),
      field('consequence', $.block),
      optional(seq(
        'else',
        field('alternative', choice($.if_statement, $.block)),
      )),
    )),

    when_statement: $ => prec.right(seq(
      'when',
      field('condition', $._expression),
      field('consequence', $.block),
      optional(seq(
        'else',
        field('alternative', choice($.when_statement, $.block)),
      )),
    )),

    when_for_statement: $ => seq(
      'when',
      'for',
      field('iterable', $._expression),
      '->',
      field('capture', alias($.when_for_capture, $.for_capture)),
      field('body', $.block),
    ),

    when_for_capture: $ => seq(
      $.identifier,
      optional(seq(',', $.identifier)),
    ),

    while_statement: $ => seq(
      'while',
      field('condition', $._expression),
      field('body', $.block),
    ),

    loop_statement: $ => seq(
      'loop',
      field('body', $.block),
    ),

    for_statement: $ => choice(
      // C-style 3-clause for: for mut i: i32 = 0; i < 10; i += 1 { ... }
      seq(
        'for',
        choice(
          field('initializer', $.var_declaration),
          seq(
            optional(field('initializer', choice($.assignment_expression, $._expression))),
            ';',
          ),
        ),
        optional(field('condition', $._expression)),
        ';',
        optional(field('update', choice($.assignment_expression, $._expression))),
        field('body', $.block),
      ),
      // Range / iterable for: for 0..n -> i { ... }
      seq(
        'for',
        field('iterable', choice($.range_expression, $._expression)),
        '->',
        field('capture', $.for_capture),
        field('body', $.block),
      ),
    ),

    range_expression: $ => seq(
      field('start', $._expression),
      field('operator', choice('..', '..=')),
      field('end', $._expression),
    ),

    for_capture: $ => $.identifier,

    switch_statement: $ => seq(
      'switch',
      field('value', $._expression),
      '{',
      repeat($.switch_arm),
      '}',
    ),

    switch_arm: $ => seq(
      field('pattern', choice(
        'else',
        commaSep1($._expression),
      )),
      '=>',
      field('body', choice(
        $.block,
        $.var_declaration,
        $.defer_statement,
        $.errdefer_statement,
        $.return_statement,
        $.break_statement,
        $.continue_statement,
        $.if_statement,
        $.when_statement,
        $.when_for_statement,
        $.while_statement,
        $.loop_statement,
        $.for_statement,
        $.switch_statement,
        $.assignment_statement,
        $.expression_statement,
      )),
    ),

    defer_statement: $ => seq(
      'defer',
      field('body', $._statement),
    ),

    errdefer_statement: $ => seq(
      'errdefer',
      optional(seq('->', field('capture', $.identifier))),
      field('body', $._statement),
    ),

    return_statement: $ => seq('return', optional(field('value', $._expression)), ';'),
    break_statement: _ => seq('break', ';'),
    continue_statement: _ => seq('continue', ';'),

    assignment_expression: $ => seq(
      field('left', $._expression),
      field('operator', choice(
        '=', '+=', '-=', '*=', '/=', '%=', '&=', '^=', '|=', '<<=', '>>=',
      )),
      field('right', $._expression),
    ),

    assignment_statement: $ => seq(
      field('left', $._expression),
      field('operator', choice(
        '=', '+=', '-=', '*=', '/=', '%=', '&=', '^=', '|=', '<<=', '>>=',
      )),
      field('right', $._expression),
      ';',
    ),

    expression_statement: $ => seq($._expression, ';'),

    // ------------------------------------------------------------------------
    // Expressions
    // ------------------------------------------------------------------------
    _expression: $ => choice(
      $.catch_expression,
      $.try_expression,
      $.binary_expression,
      $.unary_expression,
      $.postfix_expression,
      $.primary_expression,
    ),

    catch_expression: $ => prec.right(PREC.catch, seq(
      field('value', $._expression),
      'catch',
      optional(seq('->', field('capture', $.identifier))),
      field('fallback', choice($.block, $._expression)),
    )),

    try_expression: $ => prec.right(PREC.unary, seq(
      'try',
      field('operand', $._expression),
    )),

    binary_expression: $ => choice(
      prec.left(PREC.log_or, seq(field('left', $._expression), field('operator', 'or'), field('right', $._expression))),
      prec.left(PREC.log_and, seq(field('left', $._expression), field('operator', 'and'), field('right', $._expression))),
      prec.left(PREC.equality, seq(field('left', $._expression), field('operator', choice('==', '!=')), field('right', $._expression))),
      prec.left(PREC.relational, seq(field('left', $._expression), field('operator', choice('<', '<=', '>', '>=')), field('right', $._expression))),
      prec.left(PREC.bit_or, seq(field('left', $._expression), field('operator', '|'), field('right', $._expression))),
      prec.left(PREC.bit_xor, seq(field('left', $._expression), field('operator', '^'), field('right', $._expression))),
      prec.left(PREC.bit_and, seq(field('left', $._expression), field('operator', '&'), field('right', $._expression))),
      prec.left(PREC.shift, seq(field('left', $._expression), field('operator', choice('<<', '>>')), field('right', $._expression))),
      prec.left(PREC.add, seq(field('left', $._expression), field('operator', choice('+', '-', '++')), field('right', $._expression))),
      prec.left(PREC.mul, seq(field('left', $._expression), field('operator', choice('*', '/', '%')), field('right', $._expression))),
    ),

    unary_expression: $ => prec.right(PREC.unary, choice(
      seq(field('operator', choice('+', '-', '!', '~')), field('operand', $._expression)),
      seq(
        field('operator', '&'),
        'raw',
        optional('mut'),
        field('operand', $._expression),
      ),
      seq(
        field('operator', '&'),
        optional('mut'),
        field('operand', $._expression),
      ),
    )),

    postfix_expression: $ => choice(
      $.deref_expression,
      $.field_expression,
      $.call_expression,
      $.index_expression,
      $.slice_expression,
    ),

    deref_expression: $ => prec.left(PREC.postfix, seq(
      field('operand', $._expression),
      field('operator', choice('.*', '.&')),
    )),

    field_expression: $ => prec.left(PREC.postfix, seq(
      field('object', $._expression),
      '.',
      field('field', $.identifier),
    )),

    call_expression: $ => prec.left(PREC.postfix, seq(
      field('function', $._expression),
      field('arguments', $.argument_list),
    )),

    argument_list: $ => seq(
      '(',
      optional(seq(
        commaSep1(choice(
          $.spread_argument,
          $._expression,
          $.pointer_type,
          $.reference_type,
          $.multi_pointer_type,
          $.slice_type,
          $.array_type,
          $.error_union_type,
          $.proc_type,
        )),
        optional(','),
      )),
      ')',
    ),

    spread_argument: $ => seq(
      '...',
      field('value', $._expression),
    ),

    index_expression: $ => prec.left(PREC.postfix, seq(
      field('object', $._expression),
      '[',
      field('index', $._expression),
      ']',
    )),

    slice_expression: $ => prec.left(PREC.postfix, seq(
      field('object', $._expression),
      '[',
      optional(field('start', $._expression)),
      field('operator', '..'),
      optional(field('end', $._expression)),
      ']',
    )),

    primary_expression: $ => choice(
      $.integer_literal,
      $.float_literal,
      $.string_literal,
      $.char_literal,
      $.boolean_literal,
      $.null_literal,
      $.generic_value,
      prec(-1, $.primitive_type),
      $.type_builtin_call,
      $.builtin_call,
      $.anon_struct_literal,
      $.struct_literal,
      $.enum_literal,
      $.array_literal,
      $.parenthesized_expression,
      $.identifier,
      alias('raw', $.identifier),
    ),

    generic_value: $ => seq('$', field('name', $.identifier)),

    // Builtins that take a type as their first argument
    type_builtin_call: $ => choice(
      seq(
        '@',
        field('name', choice('cast', 'bit_cast', 'va_arg', 'has_field')),
        '(',
        field('type', $._type),
        ',',
        field('value', $._expression),
        ')',
      ),
      seq(
        '@',
        field('name', choice(
          'size_of', 'align_of', 'type_name', 'fields_of',
          'is_int', 'is_float', 'is_signed', 'is_unsigned',
          'is_bool', 'is_pointer', 'is_ref', 'is_slice',
          'is_array', 'is_struct', 'is_union', 'is_enum',
        )),
        '(',
        field('type', $._type),
        ')',
      ),
    ),

    // Expression builtins (19):
    //   @min, @max, @clamp, @abs, @assert, @assert_eq, @error_name,
    //   @va_start, @va_end, @va_copy, @compile_error, @field, @enum_name,
    //   @has_feature, @target_os, @target_arch, @target_pointer_width,
    //   @target_endian, @build_profile
    builtin_call: $ => seq(
      '@',
      field('name', $.identifier),
      field('arguments', alias($.builtin_argument_list, $.argument_list)),
    ),

    builtin_argument_list: $ => seq(
      '(',
      optional(commaSep1($._expression)),
      ')',
    ),

    // .{ .x = 1, .y = 2 } or .{}
    anon_struct_literal: $ => seq(
      '.',
      '{',
      optional(seq(
        commaSep1($.field_initializer),
        optional(','),
      )),
      '}',
    ),

    // Point { .x = 1, .y = 2 } or Person(str, i32) { .first = "a", .second = 1 }
    struct_literal: $ => prec(-1, seq(
      field('type', choice($.generic_type, $.qualified_type, $.type_identifier)),
      '{',
      optional(seq(
        commaSep1($.field_initializer),
        optional(','),
      )),
      '}',
    )),

    field_initializer: $ => seq(
      '.',
      field('name', $.identifier),
      '=',
      field('value', $._expression),
    ),

    // .Normal, .Insert
    enum_literal: $ => seq('.', field('variant', $.identifier)),

    // [1, 2, 3], [0; 16], or []
    array_literal: $ => seq(
      '[',
      optional(choice(
        seq(field('value', $._expression), ';', field('count', $._expression)),
        seq(commaSep1($._expression), optional(',')),
      )),
      ']',
    ),

    parenthesized_expression: $ => seq('(', $._expression, ')'),

    // ------------------------------------------------------------------------
    // Literals & Identifiers
    // ------------------------------------------------------------------------
    integer_literal: _ => token(choice(
      /0[xX][0-9a-fA-F]+(_[0-9a-fA-F]+)*/,
      /0[bB][01]+(_[01]+)*/,
      /0[oO][0-7]+(_[0-7]+)*/,
      /[0-9]+(_[0-9]+)*/,
    )),

    float_literal: _ => token(choice(
      /[0-9]+(_[0-9]+)*\.[0-9]+(_[0-9]+)*([eE][+-]?[0-9]+(_[0-9]+)*)?/,
      /[0-9]+(_[0-9]+)*[eE][+-]?[0-9]+(_[0-9]+)*/,
    )),

    string_literal: $ => seq(
      '"',
      repeat(choice(
        $.escape_sequence,
        token.immediate(prec(1, /[^"\\\r\n]+/)),
      )),
      '"',
    ),

    char_literal: $ => seq(
      "'",
      choice(
        $.escape_sequence,
        token.immediate(prec(1, /[^'\\\r\n]/)),
      ),
      "'",
    ),

    escape_sequence: _ => token.immediate(seq(
      '\\',
      choice(
        /[nrt0\\'"]/,
        /x[0-9a-fA-F]{2}/,
      ),
    )),

    boolean_literal: _ => choice('true', 'false'),
    null_literal: _ => 'nullptr',

    identifier: _ => /[a-zA-Z_][a-zA-Z0-9_]*/,
  },
});
