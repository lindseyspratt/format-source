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


:- object(fp_format_directives,
	imports([dctg_evaluate])).

	:- info([
		version is 1:0:0,
		author is 'Lindsey Spratt',
		date is 2022-02-22,
		comment is 'DCTG for a Prolog comment body for format-prolog system.'
	]).

	:- public(start_skip_directiveDCTG/3).
	:- mode(start_skip_directiveDCTG(-term, +list, -list), one).
	:- info(start_skip_directiveDCTG/3, [
		comment is 'Parse ``Tokens`` as a Prolog ``start`` skip directive to create the annotated abstract syntax tree ``Tree``.',
		argnames is ['Tree', 'Tokens', 'Remainder']
	]).

	:- public(end_skip_directiveDCTG/3).
	:- mode(end_skip_directiveDCTG(-term, +list, -list), one).
	:- info(end_skip_directiveDCTG/3, [
		comment is 'Parse ``Tokens`` as a Prolog ``end`` skip directive to create the annotated abstract syntax tree ``Tree``.',
		argnames is ['Tree', 'Tokens', 'Remainder']
	]).

	:- public(format_directiveDCTG/3).
	:- mode(format_directiveDCTG(-term, +list, -list), zero_or_one).
	:- info(format_directiveDCTG/3, [
		comment is 'Parse ``Tokens`` as a Prolog format directive to create the annotated abstract syntax tree ``Tree``.',
		argnames is ['Tree', 'Tokens', 'Remainder']
	]).

	:- uses(fpu_output_position, [adjusted_pos/2, pos/1, fp_write/1]).
	:- uses(fpu_node_evaluation, [eval_goal/1]).
	:- uses(fp_whitespace_handling, [nnl_wlsDCTG/3]).
	:- uses(fp_named_characters, [lparenDCTG/3, rparenDCTG/3, commaDCTG/3]).
	:- uses(list, [memberchk/2]).
	
	^^(A, B) :- ::eval(A, B).
	
	/*------------------------------------------------------------------*/

	start_skip_directive ::=
		format_key ^^ F,
		[t("off"), t("$")]
	 <:> display ::-
			F ^^ display,
			fp_write('off$').



	/*------------------------------------------------------------------*/

	end_skip_directive ::=
		format_key ^^ F,
		[t("on"), t("$")]
	 <:> display ::-
			F ^^ display,
			fp_write('on$').



	/*------------------------------------------------------------------*/

	format_directive ::=
		format_key ^^ K,
		nnl_wls,
		declaration ^^ Goal,
		nnl_wls,
		[t("$")],
		{eval_goal(Goal)}
	 <:> display(Col) ::-
			adjusted_pos(Col, Start),
			pos(Start),
			K ^^ display,
			Goal ^^ display,
			fp_write('$').

	% Only these two declarations are meaningful inside a comment. Parse
	% and print them on one line, even when they exceed the right margin.
	declaration ::=
		[t(Codes)],
		{	atom_codes(Name, Codes),
			memberchk(Name, [op, opclass])
		},
		lparen,
		argument(A) ^^ First, comma,
		argument(B) ^^ Second, comma,
		last_argument(Name, C) ^^ Third,
		rparen,
		{Term =.. [Name, A, B, C]}
	 <:> (functor(Name)),
		 (args([First, Second, Third])),
		 (display ::- fp_write(Term)).

	% The two disjunction layouts are the only compound class names.
	last_argument(opclass, disjunction(N)) ::=
		nnl_wls,
		[t("disjunction")], lparen, argument(Variant), rparen,
		{	(Variant == '1' -> N = 1; Variant == '2', N = 2) },
		nnl_wls
	 <:> functor(disjunction(N)).

	last_argument(_, Atom) ::=
		argument(Atom)
	 <:> functor(Atom).

	argument(Atom) ::=
		nnl_wls,
		[t(Codes)],
		{	atom_codes(Atom, Codes),
			\+ memberchk(Atom, ['/*', '*/', '%', '$'])
		},
		nnl_wls
	 <:> functor(Atom).


	/*------------------------------------------------------------------*/

	format_key ::=
		[t("$"), t("fmt"), t(":")]
	 <:> display ::-
			fp_write('$fmt:').

:- end_object.
