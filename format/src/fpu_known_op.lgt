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


:- object(fpu_known_op).

	:- info([
		version is 1:0:0,
		author is 'Lindsey Spratt',
		date is 2022-02-22,
		comment is 'Resolve source declarations, language defaults and backend operators.'
	]).

	:- public(known_op/4).
	:- mode(known_op(?integer, ?atom, +atom, +atom), zero_or_more).
	:- info(known_op/4, [
		comment is 'Determine a known operator.',
		argnames is ['Prec', 'Assoc', 'Op', 'Context']
	]).
	
	:- uses(fpu_node_evaluation, [logtalk_source/0, op_fixity/2, read_op/3]).

	/*------------------------------------------------------------------*/

	% Separators take priority over every source of operator definitions.
	known_op(Prec, Assoc, Op, Context) :-
		atom(Op),
		\+ (Op == '|', Context == list),
		\+ (Op == ',', (Context == argls ; Context == list)),
		resolved_op(Op, Prec, Assoc).

	% A declaration replaces only operators of the same fixity. A zero
	% precedence masks the underlying definition without adding an operator.
	resolved_op(Op, Prec, Assoc) :-
		read_op(Prec, Assoc, Op),
		Prec > 0.
	resolved_op(Op, Prec, Assoc) :-
		base_op(Op, Prec, Assoc),
		\+ (read_op(_, Other, Op), same_fixity(Assoc, Other)).

	base_op(Op, Prec, Assoc) :-
		default_op(Op, Prec, Assoc).
	base_op(Op, Prec, Assoc) :-
		current_op(Prec, Assoc, Op),
		\+ (default_op(Op, _, Other), same_fixity(Assoc, Other)).

	same_fixity(Assoc, Other) :-
		op_fixity(Assoc, Fixity),
		op_fixity(Other, Fixity).

	default_op('|', 1100, xfy).
	default_op(Op, Prec, Assoc) :-
		logtalk_op(Op, Prec, Assoc),
		logtalk_source.

	% Logtalk core operator declarations. Keep these local to the parser
	% so loading the formatter never changes the backend operator table.
	logtalk_op('::', 600, xfy).
	logtalk_op('::', 600, fy).
	logtalk_op('^^', 600, fy).
	logtalk_op('+',  200, fy).
	logtalk_op('-',  200, fy).
	logtalk_op('?',  200, fy).
	logtalk_op('@',  200, fy).
	logtalk_op('++', 200, fy).
	logtalk_op('--', 200, fy).
	logtalk_op('<<', 400, yfx).
	logtalk_op('>>', 400, yfx).
	logtalk_op('as', 700, xfx).

:- end_object.
