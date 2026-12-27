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


:- object(fp_op).

	:- info([
		version is 1:0:0,
		author is 'Lindsey Spratt',
		date is 2022-02-24,
		comment is 'Miscellaneous utilities for format-prolog system.'
	]).

	:- public(opDCTG/6).
	:- mode(opDCTG(+integer, +atom, -integer, -term, +list, -list), one).
	:- info(opDCTG/6, [
		comment is 'Determines the operator info.',
		argnames is ['Context', 'Prec', 'Associativity', 'Tree', 'Tokens', 'Remainder']
	]).

	:- uses(fpu_known_op, [known_op/4]).
	:- uses(fpu_output_position, [pos/1, fp_write/1]).
	:- uses(fpu_string, [source_atom/2]).
	:- uses(list, [length/2]).

	/*------------------------------------------------------------------*/

	op(Context, Prec, Associativity) ::=
		op_token(Ocs),
		{	atom_codes(Spelling, Ocs),
			source_atom(Spelling, Op),
			known_op(Prec, Associativity, Op, Context),
			(	Op == ':-'
			->	Functor = '*NECK*'
			;	Functor = Op
			),
			length(Ocs, Lo),
			Len is Lo + 1
		}
	 <:> (display(Col) ::-
			pos(Col),
			fp_write(Spelling)
		),
		(len(Len)),
		(spelling(Spelling)),
		(functor(Functor)).



	/*------------------------------------------------------------------*/

	% The lexer already groups graphic operators and words. Looking
	% past a token here would scan the rest of a compact expression.
	op_token(Ocs) ::=
		[t(Ocs)].

	op_token(",") ::=
		[p(0',)].

	op_token("|") ::=
		[p(0'|)].

:- end_object.
