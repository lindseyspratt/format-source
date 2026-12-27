%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%
%  Copyright (c) 2022 Lindsey Spratt
%  SPDX-License-Identifier: MIT
%
%  Licensed under the MIT License (the "License");
%  you may not use this file except in compliance with the License.
%  You may obtain a copy of the License at
%
%      https://opensource.org/licenses/MIT
%
%  Unless required by applicable law or agreed to in writing, software
%  distributed under the License is distributed on an "AS IS" BASIS,
%  WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
%  See the License for the specific language governing permissions and
%  limitations under the License.
%
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%


:- object(format_prolog).

	:- info([
		version is 1:0:0,
		author is 'Lindsey Spratt',
		date is 2022-02-24,
		comment is 'Format Prolog and Logtalk source.'
	]).

	:- public(format_prolog/2).
	:- mode(format_prolog(+file, +file), zero_or_one).
	:- info(format_prolog/2, [
		comment is 'Format ``Source`` into ``Output``, selecting Logtalk operators by source extension. On a partial parse, write ``partial.pl`` and fail.',
		argnames is ['Source', 'Output']
	]).

	:- uses(fp_lex, [lex_file/2]).
	:- uses(fpu_output_position, [clear_output_position/0, initialize_output_position_info/0, fp_nl/0]).
	:- uses(fpu_node_evaluation, [initialize_read_info/1]).
	:- uses(format, [format/3]).
	:- uses(user, [setup_call_cleanup/3]).
	:- uses(os, [copy_file/2, delete_file/1]).

	/*------------------------------------------------------------------*/

	format_prolog(Source, Output) :-
		lex_file(Source, Tokens),
		!,
		source_language(Source, Language),
		(	format_to_file('temp.pl', full, Language, Tokens)
		->	copy_file('temp.pl', Output),
			delete_file('temp.pl')
		;	format_to_file('partial.pl', partial, Language, Tokens),
			format(user_error, 'Unable to fully parse "~w". Partial formatting is in "partial.pl".~n', [Source]),
			fail
		).

	source_language(Source, logtalk) :-
		logtalk::file_type_extension(logtalk, Extension),
		atom_concat(_, Extension, Source),
		!.
	source_language(_, prolog).

	format_to_file(File, Mode, Language, Tokens) :-
		current_output(Old),
		setup_call_cleanup(
			open(File, write, Stream),
			(	set_output(Stream),
				clear_output_position,
				initialize_output_position_info,
				initialize_read_info(Language),
				format_clause_groups(Mode, Tokens)
			),
			(set_output(Old), close(Stream))
		).

	/*------------------------------------------------------------------*/

	format_clause_groups(_, []) :- !.

	format_clause_groups(Mode, Tokens) :-
		fp_nl,
		fp_clause_group::evaluate(Tokens, RemainingTokens, Mode), % display/0 is the evaluate semantics.
		!,
		format_clause_groups(Mode, RemainingTokens).

	format_clause_groups(_, Tokens) :-
		fp_nl,
		fp_comments::evaluate(Tokens, 1),
		!.

:- end_object.
