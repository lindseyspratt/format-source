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


:- object(fpu_display_item).

	:- info([
		version is 1:0:0,
		author is 'Lindsey Spratt',
		date is 2022-02-22,
		comment is 'Display items for format-prolog system.'
	]).

	:- public(display_item/2).
	:- mode(display_item(+integer, +atom), one).
	:- info(display_item/2, [
		comment is 'Display ``Item`` with left padding of ``Indent``.',
		argnames is ['Indent', 'Item']
	]).

	:- public(display_item_list/2).
	:- mode(display_item_list(+list, +integer), one).
	:- info(display_item_list/2, [
		comment is 'Display ``Items`` with left padding of ``Indent``.',
		argnames is ['Items', 'Indent']
	]).

	:- public(display_line_comment/2).
	:- mode(display_line_comment(+integer, +list), one).
	:- info(display_line_comment/2, [
		comment is 'Write a percent comment without wrapping its contents onto an uncommented line.',
		argnames is ['Indent', 'Items']
	]).

	:- uses(fpu_output_position, [fp_nl/0, fp_write/1, pos/2, adjusted_pos/2]).
	:- uses(fpu_string, [left_trim/3]).
	:- uses(list, [member/2]).

	display_line_comment(Col, Items) :-
		pos(Col, _),
		fp_write('%'),
		forall(member(Item, Items), display_item1(Item, no)),
		fp_nl.
	
	display_item_list([], _).

	display_item_list([Item|Items], Col) :-
		display_item(Col, Item),
		display_item_list(Items, Col).

	/*------------------------------------------------------------*/

	display_item(Col, Item) :-
		adjusted_pos(Col, Ncol),
		pos(Ncol, Newline),
		display_item1(Item, Newline).


	/*------------------------------------------------------------*/

	display_item1(nl, _Newline) :-
		fp_nl.
	display_item1(w(Cs), Newline) :-
		(	Newline == yes
		->	left_trim(Cs, " ", TrimmedCs)
			/* trim blanks */
		;	TrimmedCs = Cs
		),
		atom_codes(W, TrimmedCs),
		fp_write(W).
	display_item1(t(Cs), _) :-
		atom_codes(T, Cs),
		fp_write(T).
	display_item1(p(C), _) :-
		atom_codes(P, [C]),
		fp_write(P).

:- end_object.
