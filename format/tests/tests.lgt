% SPDX-License-Identifier: MIT

:- object(tests,
	extends(lgtunit)).

	:- uses(timeout, [call_with_timeout/2]).
	:- uses(user, [op/3 as reader_op/3]).
	:- uses(fp_lex, [lex//1]).
	:- uses(fpu_output_position, [clear_output_position/0, current_column/1, fp_write/2, fp_writenl/2, fp_nl/1, fp_tab/2, pos/1]).
	:- uses(fpu_node_evaluation, [read_op/3, read_operator_class/3, retract_read_info/0]).
	:- uses(fpu_known_op, [known_op/4]).

	test(wrap_for_signals, variant(Clauses, Expected)) :-
		Source = '\'$wrap_for_signals\'(true, true) :- !.\n\'$wrap_for_signals\'(G, call_thread_signal_atomic(G)).\n',
		Expected = [('$wrap_for_signals'(true, true) :- !), '$wrap_for_signals'(G, call_thread_signal_atomic(G))],
		formatted(Source, _, Clauses).

	test(nested_delimiters, true(Clauses == [f(g(x)), p([h([a])], {k(b)}, (c, d))])) :-
		formatted('f(g(x)).\np([h([a])], {k(b)}, (c, d)).\n', _, Clauses).

	% Exercise the formatter timeout with no whitespace to stop operator scanning.
	test(compact_list, true(Clauses == [p(Items)])) :-
		integer::sequence(1, 64, Items),
		{atomic_list_concat(Items, ',', Body)},
		{atomic_list_concat(['p([', Body, ']).\n'], Source)},
		formatted(Source, _, Clauses).

	test(compact_arithmetic, variant(Before, After)) :-
		integer::sequence(1, 50, Numbers),
		{atomic_list_concat(Numbers, '+', Sum)},
		{atomic_list_concat(['p(X) :- X is ', Sum, '.\n'], Source)},
		round_trip(Source, Before, After).

	test(adjacent_multi_character_operators, variant(Before, After)) :-
		round_trip('p(X,Y) :- X=..[f,Y],Y=:=2**3+4//2.\n', Before, After).

	test(postfix_after_nested_call, true(Parts == [!, f(g(x))])) :-
		formatted('f(g(x)) !.\n', _, [Term]),
		Term =.. Parts.

	test(prefix_operator_as_functor, variant(Clauses, [(eval(X) :- print(X))])) :-
		formatted('eval(X) :- print(X).\n', _, Clauses).

	test(univ_with_dot_atom, variant(Clauses, [(key(X, T) :- X =.. ['.'|T])])) :-
		formatted('key(X, T) :- X =.. [(.)|T].\n', _, Clauses).

	test(dot_atom_with_layout, true(Clauses == [p('.', '.', '.')])) :-
		formatted('p(( . ), ( .), (. )).\n', _, Clauses).

	test(dot_atom_with_comments, true(Clauses == [p('.')])) :-
		formatted('p(( /* before dot */ . /* after dot */ )).\n', Text, Clauses),
		sub_atom(Text, _, _, _, 'before dot'),
		sub_atom(Text, _, _, _, 'after dot').

	test(decimal_in_expression, variant(Clauses, [(nonzero(X) :- X =\= 0.0)])) :-
		formatted('nonzero(X) :- X =\\= 0.0.\n', _, Clauses).

	test(scientific_notation, true(Clauses == [p(0.000125, 250.0, 30.0)])) :-
		formatted('p(1.25e-4, 2.5E+2, 3.0e1).\n', _, Clauses).

	test(numeric_escape_before_quote, true(Clauses == [p('A', 'A')])) :-
		formatted('p(\'\\x41\\\', \'\\101\\\').\n', _, Clauses).

	test(quoted_atom_next_to_operator, variant(Clauses, [(p(X) :- X = 'can\'t')])) :-
		formatted('p(X) :- X=\'can\\\'t\'.\n', _, Clauses).

	test(prefix_at_body_indent, variant(Clauses, [(time(G) :- \+ callable(G))])) :-
		formatted('time(G) :- \\+ callable(G).\n', _, Clauses).

	test(functor_past_margin, true(Clauses == [Expected])) :-
		Name = long_functor_name_that_ends_beyond_the_right_margin_of_seventy_columns,
		Expected =.. [Name, a],
		atom_concat(Name, '(a).\n', Source),
		formatted(Source, _, Clauses).

	test(leading_comment, true(Clauses == [(bar :- baz), (bar :- quux)])) :-
		formatted('% comment\nbar :-\nbaz.\nbar :- quux.\n', Text, Clauses),
		sub_atom(Text, _, _, _, 'comment').

	test(empty_line_comment, true(Clauses == [bar, quux])) :-
		formatted('%\nbar.\nquux.\n', _, Clauses).

	% A single character on the next line must not be consumed as decoration.
	test(empty_comment_before_split_fact, true(Clauses == [a])) :-
		formatted('%\na\n.\n', _, Clauses).

	test(empty_trailing_comment, true(Clauses == [bar, quux])) :-
		formatted('bar. %   \nquux.\n', _, Clauses).

	test(inline_block_comment, true(Clauses == [(bar :- baz)])) :-
		formatted('bar :- /* inline note */ baz.\n', Text, Clauses),
		sub_atom(Text, _, _, _, 'inline note').

	test(blank_line_in_block_comment, true(Clauses == [bar])) :-
		formatted('/* first line\n\nsecond line */\nbar.\n', Text, Clauses),
		sub_atom(Text, _, _, _, 'first line\n\n'),
		sub_atom(Text, _, _, _, 'second line').

	test(trailing_comment_at_eof, true(Clauses == [bar])) :-
		formatted('bar. % final note', Text, Clauses),
		sub_atom(Text, _, _, _, 'final note').

	test(comment_only_at_eof, true(Clauses == [])) :-
		formatted('% final note', Text, Clauses),
		sub_atom(Text, _, _, _, 'final note').

	test(block_end_in_line_comment, true(Clauses == [bar])) :-
		formatted('% before */ hidden. /* after\nbar.\n', Text, Clauses),
		sub_atom(Text, _, _, _, '% before */ hidden. /* after\n').

	test(block_end_in_rule_comment, true(Clauses == [(bar :- baz)])) :-
		formatted('bar :- % literal */ and */ again\nbaz.\n', Text, Clauses),
		sub_atom(Text, _, _, _, '% literal */ and */ again\n').

	test(adjacent_line_comments, true(Clauses == [bar])) :-
		formatted('% ordinary note\n%*/\n% unmatched /*\nbar.\n', Text, Clauses),
		sub_atom(Text, _, _, _, '/* ordinary note */'),
		sub_atom(Text, _, _, _, '%*/\n% unmatched /*\n').

	test(block_end_at_eof, true(Clauses == [bar])) :-
		formatted('bar. % literal \\*/', Text, Clauses),
		sub_atom(Text, _, _, _, '% literal \\*/').

	test(block_end_in_long_line_comment, true(Clauses == [bar])) :-
		Comment = '% This line extends beyond the formatter margin and must stay commented */ hidden.',
		atom_concat(Comment, '\nbar.\n', Source),
		formatted(Source, Text, Clauses),
		sub_atom(Text, _, _, _, Comment).

	test(unterminated_block_comment, fail) :-
		fp_comment::commentDCTG(_, [t("/*"), w(" "), t("unfinished")], []).

	test(directive_before_block_comment, true(Clauses == [bar, quux])) :-
		formatted('% $fmt:\n/*$ text */ bar.\nquux.\n', Text, Clauses),
		sub_atom(Text, _, _, _, 'text').

	test(directive_stops_at_newline, fail) :-
		directive("$fmt:op(500,xfy,\nfoo)$").

	test(directive_stops_at_block_end, fail) :-
		directive("$fmt: */$").

	test(block_end_inside_directive_argument, fail) :-
		directive("$fmt:op(500,xfy,*/)$").

	test(unknown_directive, fail) :-
		directive("$fmt:hello$").

	test(invalid_operator_precedence, fail) :-
		directive("$fmt:op(high,xfy,foo)$").

	test(invalid_operator_class, fail, [cleanup(retract_read_info)]) :-
		directive("$fmt:opclass(foo,clause,unknown)$").

	test(operator_directive, true(Prec == 500), [cleanup(retract_read_info)]) :-
		directive("$fmt:op(500,xfy,foo)$"),
		read_op(Prec, xfy, foo).

	test(operator_class_directive, true(Class == conjunction), [cleanup(retract_read_info)]) :-
		directive("$fmt: opclass(foo, clause, conjunction)$"),
		read_operator_class(foo, clause, Class).

	test(disjunction_class_directive, true(Class == disjunction(2)), [cleanup(retract_read_info)]) :-
		directive("$fmt:opclass(foo,clause,disjunction(2))$"),
		read_operator_class(foo, clause, Class).

	test(directive_in_block_comment, true, [cleanup(retract_read_info)]) :-
		Source = '/* local declaration\n  $fmt:op(500,xfy,foo)$ */\na foo b.\n',
		in_test_directory(format_file(Source, Text)),
		sub_atom(Text, _, _, _, 'a foo b.').

	test(operator_scope, true, [cleanup(retract_read_info)]) :-
		formatted('% $fmt:op(500,xfy,foo)$\nbar.\n', _, [bar]),
		read_op(500, xfy, foo),
		formatted('baz.\n', _, [baz]),
		\+ read_op(_, _, foo).

	test(declared_operator_in_clause, true, [cleanup(retract_read_info)]) :-
		in_test_directory(format_file('% $fmt:op(500,xfy,foo)$\na foo b.\n', Text)),
		sub_atom(Text, _, _, _, 'a foo b.').

	test(functional_operator_directive, true, [cleanup(retract_read_info)]) :-
		in_test_directory(format_file(':-(op(500,xfy,foo)).\na foo b.\n', Text)),
		read_op(500, xfy, foo),
		sub_atom(Text, _, _, _, 'a foo b.').

	test(functional_rule_is_not_directive, true, [cleanup(retract_read_info)]) :-
		in_test_directory(format_file(':-(p, op(500,xfy,foo)).\n', _)),
		\+ read_op(_, _, foo).

	test(unrelated_directive_arities, variant(Before, After), [cleanup(retract_read_info)]) :-
		round_trip(':-(op(hello)).\n:- op(a, b).\n:-(opclass(foo)).\n', Before, After),
		\+ read_op(_, _, _),
		\+ read_operator_class(_, _, _).

	test(quoted_comma_after_quoted_atom, variant(Before, After)) :-
		round_trip('p :- \'abc\' \',\' \'def\'.\n', Before, After).

	test(escaped_comma_after_quoted_atom, variant(Before, After)) :-
		round_trip('p :- \'abc\' \'\\x2c\\\' /* note */ \'def\'.\n', Before, After).

	test(quoted_operator_declaration, variant(Before, After), [cleanup(retract_read_info)]) :-
		Source = '\':-\'(\'op\'(500,\'xfy\',\'foo\')).\na foo b.\nc \'foo\' d.\n',
		operator_round_trip(Source, Text, Before, After),
		sub_atom(Text, _, _, _, 'a foo b.'),
		sub_atom(Text, _, _, _, 'c \'foo\' d.').

	test(escaped_operator_name, variant(Before, After), [cleanup(retract_read_info)]) :-
		operator_round_trip(':-(op(500,xfy,\'\\x66\\oo\')).\na foo b.\n', Text, Before, After),
		sub_atom(Text, _, _, _, '\'\\x66\\oo\''),
		sub_atom(Text, _, _, _, 'a foo b.').

	test(bound_operator_name, variant(Before, After), [cleanup(retract_read_info)]) :-
		operator_round_trip(':- Op = foo, op(500, xfy, Op).\na foo b.\n', _, Before, After),
		\+ read_op(_, _, 'Op').

	test(bound_operator_list, variant(Before, After), [cleanup(retract_read_info)]) :-
		round_trip(':- [foo,bar] = Ops, op(500,xfy,Ops).\n', Before, After),
		read_op(500, xfy, foo),
		read_op(500, xfy, bar).

	test(runtime_operator_name, variant(Before, After), [cleanup(retract_read_info)]) :-
		round_trip(':- member(Op,[foo,bar]), op(500,xfy,Op).\n', Before, After),
		\+ read_op(_, _, _).

	test(runtime_operator_list, variant(Before, After), [cleanup(retract_read_info)]) :-
		round_trip(':- get_name(Op), op(500,xfy,[foo,Op]).\n', Before, After),
		\+ read_op(_, _, _).

	test(operator_binding_scope, variant(Before, After), [cleanup(retract_read_info)]) :-
		round_trip(':- Op = foo, true.\n:- op(500,xfy,Op).\n', Before, After),
		\+ read_op(_, _, _).

	test(canonical_operator_list, variant(Before, After), [cleanup(retract_read_info)]) :-
		operator_round_trip(':-(op(500,xfy,\'.\'(foo,[]))).\na foo b.\n', _, Before, After),
		\+ read_op(_, _, '.').

	test(quoted_empty_list_tail, variant(Before, After), [cleanup(retract_read_info)]) :-
		operator_round_trip(':- op(500,xfy,[foo|\'[]\']).\na foo b.\n', _, Before, After).

	test(operator_name_list, true(Names == [foo, bar, '~>']), [cleanup(retract_read_info)]) :-
		Source = ':-(op(500,xfy,[foo,bar,\'~>\'])).\na foo b bar c ~> d.\n',
		in_test_directory(format_file(Source, Text)),
		findall(Name, read_op(500, xfy, Name), Names),
		sub_atom(Text, _, _, _, 'a foo b bar c ~> d.').

	test(operator_name_list_tail, true(Names == [foo, bar]), [cleanup(retract_read_info)]) :-
		in_test_directory(format_file(':- op(500,xfy,[foo|[bar]]).\na foo b bar c.\n', _)),
		findall(Name, read_op(500, xfy, Name), Names).

	test(invalid_operator_name_list, true, [cleanup(retract_read_info)]) :-
		in_test_directory(\+ format_file(':-(op(500,xfy,[foo,bar(x)])).\n', _)),
		\+ read_op(_, _, _).

	test(non_atom_operator_name, true, [cleanup(retract_read_info)]) :-
		in_test_directory(\+ format_file(':- op(500,xfy,[foo,12]).\n', _)),
		\+ read_op(_, _, _).

	test(invalid_list_with_variable, true, [cleanup(retract_read_info)]) :-
		in_test_directory(\+ format_file(':- op(500,xfy,[foo,12,Op]).\n', _)),
		\+ read_op(_, _, _).

	test(quoted_operator_class, true, [cleanup(retract_read_info)]) :-
		in_test_directory(format_file(':-(opclass(\'foo\',\'clause\',\'conjunction\')).\n', _)),
		read_operator_class(foo, clause, conjunction).

	test(disjunction_operator_classes, variant(Before, After), [cleanup(retract_read_info)]) :-
		Source = ':- opclass(foo,clause,disjunction(1)).\n:- opclass(bar,clause,\'disjunction\'(2)).\n',
		round_trip(Source, Before, After),
		read_operator_class(foo, clause, disjunction(1)),
		read_operator_class(bar, clause, disjunction(2)).

	test(compound_conjunction_class, true, [cleanup(retract_read_info)]) :-
		in_test_directory(\+ format_file(':- opclass(foo,clause,\'conjunction\'(oops)).\n', _)),
		\+ read_operator_class(_, _, _).

	test(invalid_disjunction_variant, true, [cleanup(retract_read_info)]) :-
		in_test_directory(\+ format_file(':- opclass(foo,clause,disjunction(3)).\n', _)),
		\+ read_operator_class(_, _, _).

	test(word_operator_as_conjunction, true, [cleanup(retract_read_info)]) :-
		Source = '% $fmt:op(500,xfy,foo)$\n% $fmt:opclass(foo,clause,conjunction)$\na foo b.\n',
		in_test_directory(format_file(Source, Text)),
		sub_atom(Text, _, _, _, 'a foo\nb.').

	test(long_directive_round_trip, true, [cleanup(retract_read_info)]) :-
		Source = '% $fmt:op(500,xfy,operator_with_a_long_name_that_exceeds_the_right_margin)$\na operator_with_a_long_name_that_exceeds_the_right_margin b.\n',
		in_test_directory(format_file(Source, First)),
		in_test_directory(format_file(First, Second)),
		sub_atom(Second, _, _, _, 'a operator_with_a_long_name_that_exceeds_the_right_margin b.').

	test(logtalk_formatter_source, variant(Before, After), [cleanup(retract_read_info)]) :-
		::file_path('../src/format_prolog.lgt', Input),
		in_test_directory((
			call_with_timeout(format_prolog::format_prolog(Input, 'output.lgt'), 20),
			\+ os::file_exists('partial.pl'),
			reader::file_to_terms(Input, Before),
			reader::file_to_terms('output.lgt', After)
		)).

	test(logtalk_operators, variant(Before, After), [cleanup(retract_read_info)]) :-
		Source = ':- object(sample).\n:- uses(user,[op/3 as reader_op/3]).\n:- mode(t(+type,-type,?type,@type,++type,--type),zero_or_more).\nt(A,B,C,D,E,F) :- obj::p(A), ::p(B), ^^p(C), obj << p(D), call([X]>>p(X),E), obj::other::p(F).\n:- end_object.\n',
		logtalk_round_trip(Source, Before, After),
		findall(P-S, known_op(P, S, '::', clause), Sends),
		msort(Sends, [600-fy, 600-xfy]),
		forall(list::member(Op, ['+', '-', '?', '@', '++', '--']), known_op(200, fy, Op, argls)),
		known_op(400, yfx, '<<', clause),
		known_op(400, yfx, '>>', clause),
		known_op(700, xfx, 'as', list).

	test(logtalk_and_dctg_operators, variant(Before, After), [cleanup(retract_read_info)]) :-
		logtalk_round_trip(':- object(sample).\np(T) :- ^^p(T), T ^^ display.\n:- end_object.\n', Before, After),
		known_op(600, fy, '^^', clause),
		known_op(650, yfx, '^^', clause).

	% Logtalk normally installs as/2 in the backend. Exercise both a
	% missing definition and a conflicting definition without relying on it.
	test(logtalk_extension, true, [
		setup(set_alias_operator(0, xfx, Saved)), cleanup(restore_alias_operator(Saved))
	]) :-
		in_test_directory(format_file('input.logtalk', ':- uses(obj,[p/1 as q/1]).\n', _)),
		known_op(700, xfx, 'as', list),
		\+ {current_op(_, _, 'as')},
		in_test_directory(format_file('sample.pl', 'p.\n', _)),
		\+ known_op(_, _, 'as', list).

	test(logtalk_backend_conflict, true, [
		setup(set_alias_operator(500, yfx, Saved)), cleanup(restore_alias_operator(Saved))
	]) :-
		in_test_directory(format_file('input.lgt', ':- uses(obj,[p/1 as q/1]).\n', _)),
		findall(P-S, known_op(P, S, 'as', list), [700-xfx]),
		{current_op(500, yfx, 'as')},
		in_test_directory(format_file('input.pl', 'a as b as c.\n', _)),
		findall(P-S, known_op(P, S, 'as', list), [500-yfx]).

	test(logtalk_partial_pass, true, [
		setup(set_alias_operator(0, xfx, Saved)), cleanup(restore_alias_operator(Saved))
	]) :-
		Source = ':- uses(obj,[p/1 as q/1]).\n:- op(0,xfx,as).\na unknown_operator b.\n',
		in_test_directory((
			write_file('input.lgt', Source),
			\+ call_with_timeout(format_prolog::format_prolog('input.lgt', 'output.pl'), 5),
			reader::file_to_codes('partial.pl', Codes),
			atom_codes(Partial, Codes),
			sub_atom(Partial, _, _, _, 'p / 1 as q / 1'),
			sub_atom(Partial, _, _, _, 'a unknown_operator b.')
		)).

	test(logtalk_source_override, true, [cleanup(retract_read_info)]) :-
		Source = ':- op(550,yfx,\'::\').\n:- op(500,xfx,\'::\').\np :- ::q, obj::r.\n',
		in_test_directory(format_file('input.lgt', Source, _)),
		findall(P-S, known_op(P, S, '::', clause), Ops),
		msort(Ops, [500-xfx, 600-fy]).

	test(logtalk_disable_infix, true, [cleanup(retract_read_info)]) :-
		in_test_directory(format_file('input.lgt', ':- op(0,xfx,\'::\').\np :- ::q.\n', _)),
		findall(P-S, known_op(P, S, '::', clause), [600-fy]).

	test(logtalk_entity_scope, true, [cleanup(retract_read_info)]) :-
		Source = ':- object(first).\n:- op(500,xfy,localop).\nt :- a localop b.\n:- end_object.\n:- object(second).\nt :- a localop b.\n:- end_object.\n',
		in_test_directory((
			write_file('input.lgt', Source),
			\+ call_with_timeout(format_prolog::format_prolog('input.lgt', 'output.pl'), 5),
			\+ os::file_exists('output.pl'),
			reader::file_to_codes('partial.pl', Codes),
			atom_codes(Partial, Codes),
			sub_atom(Partial, _, _, _, '***** Begin Skip *****')
		)),
		\+ read_op(_, _, localop).

	test(logtalk_restore_file_declarations, true, [cleanup(retract_read_info)]) :-
		Source = ':- op(500,xfy,sharedop).\n:- opclass(sharedop,clause,general).\n:- category(cat,implements(p)).\n:- op(600,yfx,sharedop).\n:- opclass(sharedop,clause,conjunction).\na sharedop b.\n:- end_category.\n:- object(other).\na sharedop b.\n:- end_object.\n',
		in_test_directory(format_file('input.logtalk', Source, Text)),
		sub_atom(Text, _, _, _, 'a sharedop\nb.'),
		sub_atom(Text, _, _, _, 'a sharedop b.'),
		findall(P-S, known_op(P, S, sharedop, clause), [500-xfy]),
		read_operator_class(sharedop, clause, general).

	test(logtalk_scoped_declarations, true, [cleanup(retract_read_info)]) :-
		Source = ':- protocol(proto,extends(base)).\n:- public(op(500,xfy,protocolop)).\n:- end_protocol.\n:- object(obj,implements(proto)).\n:- uses(lib,[p/1,op(500,xfy,importedop)]).\n:- protected([op(600,xfy,firstop),q/1]).\n:- private((r/1,op(700,xfy,secondop))).\na importedop b firstop c secondop d.\n:- end_object.\n',
		in_test_directory(format_file('input.lgt', Source, Text)),
		sub_atom(Text, _, _, _, 'a importedop b firstop c secondop d.'),
		\+ read_op(_, _, _).

	test(logtalk_explicit_local_operator, true, [cleanup(retract_read_info)]) :-
		Source = ':- object(obj).\n:- op(500,xfy,localop).\na localop b.\n:- end_object.\n',
		in_test_directory(format_file('input.lgt', Source, Text)),
		sub_atom(Text, _, _, _, 'a localop b.'),
		\+ known_op(_, _, localop, clause),
		\+ {current_op(_, _, localop)}.

	test(prolog_directives_keep_file_scope, true, [cleanup(retract_read_info)]) :-
		Source = ':- object(first).\n:- op(500,xfy,localop).\n:- end_object.\na localop b.\n',
		in_test_directory(format_file(Source, _)),
		read_op(500, xfy, localop).

	test(partial_format_fails) :-
		in_test_directory(check_partial_format).

	test(fresh_stream_write, true(Column == 4)) :-
		capture(Stream, fp_write(Stream, abc), abc, Column).

	test(fresh_stream_tab, true(Column == 3)) :-
		capture(Stream, fp_tab(Stream, 2), '  ', Column).

	test(alias_write_shares_column, true(Column == 4)) :-
		capture(Stream, [alias(format_test_output)], (
			fp_write(Stream, a),
			fp_write(format_test_output, bc)
		), abc, Column).

	test(alias_tab_shares_column, true(Column == 5)) :-
		capture(Stream, [alias(format_test_output)], (
			fp_write(Stream, a),
			fp_tab(format_test_output, 2),
			fp_write(Stream, b)
		), 'a  b', Column).

	test(alias_writenl_resets_before_padding, true(Column == 3)) :-
		capture(Stream, [alias(format_test_output)], (
			set_output(Stream),
			fp_write(Stream, abc),
			fp_writenl(format_test_output, foo(bar)),
			pos(2),
			fp_write(Stream, x)
		), 'abcfoo(bar)\n x', Column).

	test(alias_newline_resets_column, true(Column == 1)) :-
		capture(Stream, [alias(format_test_output)], (
			current_output(Old),
			fp_write(Stream, abc),
			fp_nl(format_test_output),
			current_output(After),
			After == Old
		), 'abc\n', Column).

	test(write_compound, true(Column == 9)) :-
		capture(Stream, fp_write(Stream, foo(bar)), 'foo(bar)', Column).

	test(write_after_newline, true(Column == 5)) :-
		capture(Stream, (fp_write(Stream, 'abc\nde'), fp_write(Stream, 42)), 'abc\nde42', Column).

	test(display_item_list, true(Column == 5)) :-
		capture(Stream, (
			set_output(Stream),
			fpu_display_item::display_item_list([t("a"), p(0'.)], 3)
		), '  a.', Column).

	test(display_empty_item_list, true(Column == 1)) :-
		capture(Stream, (
			set_output(Stream),
			fpu_display_item::display_item_list([], 3)
		), '', Column).

	directive(Codes) :-
		phrase(lex(Tokens), Codes),
		fp_format_directives::format_directiveDCTG(_, Tokens, []).

	set_alias_operator(Prec, Assoc, OldPrec-OldAssoc) :-
		{current_op(OldPrec, OldAssoc, 'as')},
		reader_op(Prec, Assoc, 'as').

	restore_alias_operator(Prec-Assoc) :-
		reader_op(Prec, Assoc, 'as'),
		retract_read_info.

	check_partial_format :-
		write_file('input.pl', 'a unknown_operator b.\n'),
		write_file('output.pl', 'previous.\n'),
		current_output(Old),
		setup_call_cleanup(
			open('caller.txt', write, Caller),
			(	set_output(Caller),
				\+ call_with_timeout(format_prolog::format_prolog('input.pl', 'output.pl'), 5),
				current_output(After),
				After == Caller
			),
			(set_output(Old), close(Caller))
		),
		reader::file_to_terms('output.pl', [previous]),
		reader::file_to_codes('partial.pl', Codes),
		atom_codes(Partial, Codes),
		sub_atom(Partial, _, _, _, 'a unknown_operator b.').

	:- meta_predicate(capture(*, 0, *, *)).
	:- meta_predicate(capture(*, *, 0, *, *)).

	capture(Stream, Goal, Expected, Column) :-
		capture(Stream, [], Goal, Expected, Column).

	capture(Stream, Options, Goal, Expected, Column) :-
		in_test_directory((
			clear_output_position,
			current_output(Old),
			setup_call_cleanup(
				open('capture.txt', write, Stream, Options),
				(once(Goal), set_output(Stream), current_column(Column)),
				(set_output(Old), close(Stream), clear_output_position)
			),
			reader::file_to_codes('capture.txt', Codes),
			atom_codes(Expected, Codes)
		)).

	% Install the test operator only for read-back. Formatting must
	% discover it from the input without help from the backend.
	operator_round_trip(Source, Text, Before, After) :-
		in_test_directory((
			\+ {current_op(_, _, foo)},
			format_file(Source, Text),
			read_op(500, xfy, foo),
			setup_call_cleanup(
				reader_op(500, xfy, foo),
				read_both_files(Before, After),
				reader_op(0, xfy, foo)
			)
		)).

	round_trip(Source, Before, After) :-
		in_test_directory((format_file(Source, _), read_both_files(Before, After))).

	logtalk_round_trip(Source, Before, After) :-
		in_test_directory((
			format_file('input.lgt', Source, _),
			reader::file_to_terms('input.lgt', Before),
			reader::file_to_terms('output.pl', After)
		)).

	read_both_files(Before, After) :-
		reader::file_to_terms('input.pl', Before),
		reader::file_to_terms('output.pl', After).

	formatted(Source, Text, Clauses) :-
		in_test_directory((
			format_file(Source, Text),
			reader::file_to_terms('output.pl', Clauses)
		)).

	% The formatter uses temp.pl and partial.pl in the working directory.
	% Give each case a fresh directory so stale output cannot mask a failure.
	:- meta_predicate(in_test_directory(0)).

	in_test_directory(Goal) :-
		os::working_directory(OldDirectory),
		current_output(OldOutput),
		os::temporary_directory(Parent),
		os::pid(PID),
		{atomic_list_concat(['format-source-tests-', PID], Name)},
		os::path_concat(Parent, Name, Directory),
		\+ os::directory_exists(Directory),
		setup_call_cleanup(
			os::make_directory(Directory),
			(	os::change_directory(Directory),
				call(Goal)
			),
			(	set_output(OldOutput),
				os::change_directory(OldDirectory),
				os::directory_files(Directory, Files, [type(regular), paths(absolute)]),
				forall(list::member(File, Files), os::delete_file(File)),
				os::delete_directory(Directory)
			)
		).

	write_file(File, Text) :-
		setup_call_cleanup(open(File, write, Stream), write(Stream, Text), close(Stream)).

	format_file(Source, Text) :-
		format_file('input.pl', Source, Text).

	format_file(Input, Source, Text) :-
		write_file(Input, Source),
		call_with_timeout(format_prolog::format_prolog(Input, 'output.pl'), 5),
		\+ os::file_exists('partial.pl'),
		reader::file_to_codes('output.pl', Codes),
		atom_codes(Text, Codes).

:- end_object.
