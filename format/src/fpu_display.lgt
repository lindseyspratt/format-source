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


:- object(fpu_display, 
	imports([dctg_evaluate])).

	:- info([
		version is 1:0:0,
		author is 'Lindsey Spratt',
		date is 2022-02-22,
		comment is 'Utilities for display for format-prolog system.'
	]).

	:- public(display_comment/3).
	:- mode(display_comment(+integer, +atom, +term), one).
	:- info(display_comment/3, [
		comment is 'Display the comment with annotated abstract syntax tree ``ParseTree``, indenting by ``Indent``.',
		argnames is ['Indent', 'StartToken', 'ParseTree']
	]).

	:- public(display_comment_end/3).
	:- mode(display_comment_end(+integer, +integer, +term), one).
	:- info(display_comment_end/3, [
		comment is 'Display the comment ``End`` at line count ``StartLine``, indenting by ``Indent``.',
		argnames is ['StartLine', 'Indent', 'EndToken']
	]).
	
	:- public(display_infix_term/6).
	:- mode(display_infix_term(+integer, +term, +atom, +term, +term, +term), one).
	:- info(display_infix_term/6, [
		comment is 'Display the operator ``Op`` and right-hand side ``T`` of an infix term in ``Context``, indenting by ``Indent``, with trailing comment ``Ct`` and additional comment ``Cr``.',
		argnames is ['Indent', 'Op', 'Context', 'Ct', 'Cr', 'T']
	]).
	
	:- public(display_element_list/6).
	:- mode(display_element_list(+atom, +integer, +integer, +term, +term, +term), one).
	:- info(display_element_list/6, [
		comment is 'Display padded by ``Indent`` fit to ``Len`` the head term ``T``, comment ``C``, and tail list ``L``.',
		argnames is ['Mode', 'Indent', 'Len', 'T', 'C', 'L']
	]).

	:- public(tst_display/3).
	:- mode(tst_display(+integer, +integer, +term), one).
	:- info(tst_display/3, [
		comment is 'Display padded by ``Indent`` a term structure `tail` from annotated abstract syntax tree ``Arguments`` and comment AAST ``Comments``.',
		argnames is ['Indent', 'Arguments', 'Comments']
	]).

	:- uses(fpu_output_position, [pos/1, current_line/1, current_column/1, adjusted_pos/2, adjusted_pos/3, fp_write/1, fp_tab/1, fp_nl/0]).
	:- uses(fpu_display_item, [display_item/2]).
	:- uses(fpu_operator_class, [operator_class/3]).
	:- uses(fpu_fit, [fit/5]).
	
	/*------------------------------------------------------------------*/

	^^(A, B) :- ::eval(A, B).
	
	
	/*------------------------------------------------------------------*/

	display_comment(Col, _, B) :-
		pos(Col),
		current_line(L1),
		NextCol is Col + 3,
		display_item(1, t([0'/, 0'*])), % The explicit escapes avoid syntax-coloring bug in handling "/ *"
		B ^^ display(L1, NextCol).


	/*------------------------------------------------------------------*/

	display_comment_end(StartLine, Col, End) :-
		current_line(L2),
		(	(StartLine =:= L2; End == nl)
		->	adjusted_pos(Col, 1, NextCol)
		;	NextCol = Col
		),
		pos(NextCol),
		(	End == nl
		->	fp_nl
		;	display_item(NextCol, End),
			fp_tab(1)
		).


	/*------------------------------------------------------------------*/

	display_infix_term(Col, Op, Context, Ct, Cr, T) :-
		Op ^^ functor(Opf),
		operator_class(Opf, Context, Class),
		class_indent(Class, ClassIndent),
		(
			% Rewrite the user_display_infix_term implementation to use Logtalk hook technique.
			%def(user_display_infix_term),
			%user_display_infix_term(Class, Col, Op, Ct, Cr, T)
			% -> true
			%;
			Class == neck
			->	adjusted_pos(Col, 1, Ncol1),
				Op ^^ display(Ncol1),
				adjusted_pos(Col, 1, Ncol2),
				Ct ^^ display(Ncol2),
				Ncol3 is Col + ClassIndent,
				% pos/1 adds no space at an exact fit. Keep the next
				% token separate from the neck (e.g. :- followed by \+).
				current_column(Next),
				(Next =:= Ncol3 -> fp_nl; true),
				pos(Ncol3),
				Cr ^^ display(Ncol3),
				T ^^ display(Ncol3)
			;	(	Class == conjunction
				;	Class == disjunction(2)
				)
			->	% Only a bare comma can touch the left operand. Adjacent
				% single quotes would merge two quoted atoms.
				(Op ^^ spelling(',') -> Gap = 0; Gap = 1),
				adjusted_pos(Col, Gap, Ncol1),
				Op ^^ display(Ncol1),
				adjusted_pos(Col, 1, Ncol2),
				Ct ^^ display(Ncol2),
				Cr ^^ display(Col),
				T ^^ display(Col)
			;	Class == disjunction(1)
			-> pos(Col),
				Op ^^ display(Col),
				adjusted_pos(Col, 1, Ncol1),
				Ct ^^ display(Ncol1),
				Cr ^^ display(Col),
				T ^^ display(Col)
			;	Class == dependent_clause
			->	Ncol1 is Col + ClassIndent,
				pos(Ncol1),
				Op ^^ display(Ncol1),
				adjusted_pos(Ncol1, 1, Ncol2),
				Ct ^^ display(Ncol2),
				Cr ^^ display(Ncol2),
				T ^^ display(Ncol2)
			;	Class == general
			->	adjusted_pos(Col, 1, Ncol1),
				Op ^^ display(Ncol1),
				adjusted_pos(Col, 1, Ncol2),
				Ct ^^ display(Ncol2),
				Cr ^^ display(Ncol2),
				adjusted_pos(Col, 1, Ncol3),
				T ^^ display(Ncol3)
			;	logtalk::print_message(error, format_prolog, 'display_infix_term: unrecognized class ~w.'+[Class]),
				throw(error(system_error, display_infix_term/6))
		).


	/*------------------------------------------------------------------*/

	class_indent(neck, 10) :- !.
	class_indent(dependent_clause, 1) :- !.
	class_indent(_, 0).
	

	/*------------------------------------------------------------------*/

	display_element_list(Mode, Col, Len, T, C, L) :-
		fit(Mode, Col, NextMode, Acol1, Len),
		T ^^ display(Acol1),
		adjusted_pos(Col, Acol2),
		C ^^ display(Acol2),
		L ^^ display(NextMode, Col).

	/*------------------------------------------------------------------*/

	tst_display(Col, T, C) :-
		% A functor and its opening parenthesis must stay adjacent.
		current_line(Ln1),
		fp_write('('),
		adjusted_pos(Col, Ncol1),
		T ^^ display(Ncol1),
		adjusted_pos(Col, Ncol2),
		C ^^ display(Ncol2),
		current_line(Ln2),
		(	Ln1 =:= Ln2
		->	true
		;	pos(Col)
		),
		fp_write(')').

:- end_object.

