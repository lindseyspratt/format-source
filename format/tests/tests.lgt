% SPDX-License-Identifier: MIT

:- object(tests,
	extends(lgtunit)).

	:- uses(timeout, [call_with_timeout/2]).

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

	% The formatter uses temp.pl and partial.pl in the working directory.
	% Give each case a fresh directory so stale output cannot mask a failure.
	formatted(Source, Text, Clauses) :-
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
				run_formatter(Source, Text, Clauses)
			),
			(	set_output(OldOutput),
				os::change_directory(OldDirectory),
				os::directory_files(Directory, Files, [type(regular), paths(absolute)]),
				forall(list::member(File, Files), os::delete_file(File)),
				os::delete_directory(Directory)
			)
		).

	run_formatter(Source, Text, Clauses) :-
		setup_call_cleanup(open('input.pl', write, Stream), write(Stream, Source), close(Stream)),
		call_with_timeout(format_prolog::format_prolog('input.pl', 'output.pl'), 5),
		\+ os::file_exists('partial.pl'),
		reader::file_to_codes('output.pl', Codes),
		atom_codes(Text, Codes),
		reader::file_to_terms('output.pl', Clauses).

:- end_object.
