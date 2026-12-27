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


:- object(fpu_output_position).

	:- info([
		version is 1:0:0,
		author is 'Lindsey Spratt',
		date is 2022-02-25,
		comment is 'Utilities for output for format prolog system.'
	]).

	:- public(initialize_output_position_info/0).
	:- mode(initialize_output_position_info, one).
	:- info(initialize_output_position_info/0, [
		comment is 'Initialize output position.'
	]).

	:- public(fp_write/1).
	:- mode(fp_write(+term), one).
	:- info(fp_write/1, [
		comment is 'Write `Term` on the current output stream and update the current output position.',
		argnames is ['Term']
	]).

	:- public(fp_write/2).
	:- mode(fp_write(+stream_or_alias, +term), one).
	:- info(fp_write/2, [
		comment is 'Write ``Term`` on ``StreamOrAlias`` and update its output position.',
		argnames is ['StreamOrAlias', 'Term']
	]).

	:- public(fp_writenl/1).
	:- mode(fp_writenl(+term), one).
	:- info(fp_writenl/1, [
		comment is 'Write `Term` followed by a newline on the current output stream and update the current output position.',
		argnames is ['Term']
	]).

	:- public(fp_writenl/2).
	:- mode(fp_writenl(+stream_or_alias, +term), one).
	:- info(fp_writenl/2, [
		comment is 'Write ``Term`` followed by a newline on ``StreamOrAlias`` and reset its output column.',
		argnames is ['StreamOrAlias', 'Term']
	]).

	:- public(fp_nl/0).
	:- mode(fp_nl, one).
	:- info(fp_nl/0, [
		comment is 'Write a newline on the current output stream and update the current output position.'
	]).

	:- public(fp_nl/1).
	:- mode(fp_nl(+stream_or_alias), one).
	:- info(fp_nl/1, [
		comment is 'Write a newline on ``StreamOrAlias`` and reset its output column.',
		argnames is ['StreamOrAlias']
	]).

	:- public(fp_tab/1).
	:- mode(fp_tab(+integer), one).
	:- info(fp_tab/1, [
		comment is 'Write ``Tab`` spaces on the current output stream and update the output position.',
		argnames is ['Tab']
	]).

	:- public(fp_tab/2).
	:- mode(fp_tab(+stream_or_alias, +integer), one).
	:- info(fp_tab/2, [
		comment is 'Write ``Tab`` spaces on ``StreamOrAlias`` and update its output position.',
		argnames is ['StreamOrAlias', 'Tab']
	]).

	:- public(pos/1).
	:- mode(pos(-integer), one).
	:- info(pos/1, [
		comment is 'Pads (by writing zero or more spaces) the current output position to ``Pos``, writing a newline before padding if ``Pos`` is less than the current output position.',
		argnames is ['Pos']
	]).

	:- public(pos/2).
	:- mode(pos(+integer, -term), one).
	:- info(pos/2, [
		comment is 'Pads (by writing zero or more spaces) the current output position to ``Pos``, writing a newline before padding if ``Pos`` is less than the current output position. The ``Newline`` argument is bound to ``yes`` if a newline was output, ``no`` otherwise.',
		argnames is ['Pos', 'Newline']
	]).

	:- public(adjusted_pos/2).
	:- mode(adjusted_pos(+integer, -integer), one).
	:- info(adjusted_pos/2, [
		comment is 'Calculates ``ColumnOut`` based on the current output position.',
		argnames is ['ColumnIn', 'ColumnOut']
	]).

	:- public(adjusted_pos/3).
	:- mode(adjusted_pos(+integer, +integer, -integer), one).
	:- info(adjusted_pos/3, [
		comment is 'Calculates ``ColumnOut`` based on the current output position plus ``Add`` (``AdjustedCurrent``) compared to ``ColumnIn``: if ``AdjustedCurrent`` is between ``ColumnIn`` and 70 then ``ColumnOut`` is ``AdjustedCurrent``, otherwise it is bound to ``ColumnIn``.',
		argnames is ['ColumnIn', 'Add', 'ColumnOut']
	]).

	:- public(current_line/1).
	:- mode(current_line(-integer), one).
	:- info(current_line/1, [
		comment is 'Binds ``Line`` to the current output line count.',
		argnames is ['Line']
	]).

	:- public(current_column/1).
	:- mode(current_column(-integer), one).
	:- info(current_column/1, [
		comment is 'Binds ``Col`` to the current output column.',
		argnames is ['Col']
	]).

	:- public(writeseqnl/1).
	:- mode(writeseqnl(+list), one).
	:- info(writeseqnl/1, [
		comment is 'Write a list of terms followed by a newline on current output.',
		argnames is ['List']
	]).

	:- public(clear_output_position/0).

	:- private(known_current_position_/2).
	:- dynamic(known_current_position_/2).

	clear_output_position :-
		retractall(known_current_position_(_, _)).

	% Use the same position record for an alias and its stream handle.
	output_stream(StreamOrAlias, Stream) :-
		(	atom(StreamOrAlias), stream_property(Handle, alias(StreamOrAlias))
		->	Stream = Handle
		;	Stream = StreamOrAlias
		).

	/*------------------------------------------------------------------*/

	fp_write(Symbol) :-
		current_output(Channel),
		fp_write(Channel, Symbol).

	fp_write(StreamOrAlias, Term) :-
		output_stream(StreamOrAlias, Channel),
		% Measure exactly the text we write. Most formatter tokens are atoms.
		(	atom(Term)
		->	Text = Term
		;	{format(atom(Text), '~w', [Term])}
		),
		atom_codes(Text, Codes),
		known_current_position(Channel, Column),
		column_after_write(Codes, Column, NextColumn),
		write(Channel, Text),
		set_current_position(Channel, NextColumn).

	column_after_write([], Column, Column).
	column_after_write([Code|Codes], Column, Final) :-
		(	Code =:= 10
		->	Next = 1
		;	Next is Column + 1
		),
		column_after_write(Codes, Next, Final).


	/*------------------------------------------------------------------*/

	fp_writenl(Symbol) :-
		current_output(Channel),
		fp_writenl(Channel, Symbol).

	fp_writenl(StreamOrAlias, Symbol) :-
		output_stream(StreamOrAlias, Channel),
		write(Channel, Symbol), nl(Channel),
		reset_current_position(Channel).


	/*------------------------------------------------------------------*/

	fp_tab(Count) :-
		current_output(Channel),
		fp_tab(Channel, Count).

	fp_tab(StreamOrAlias, Count) :-
		output_stream(StreamOrAlias, Channel),
		tab(Channel, Count),
		known_current_position(Channel, Column),
		NextColumn is Column + Count,
		set_current_position(Channel, NextColumn).

	tab(_, 0) :- !.
	tab(Channel, N) :-
		N > 0,
		write(Channel, ' '),
		K is N - 1,
		tab(Channel, K).


	/*------------------------------------------------------------------*/

	fp_nl :-  current_output(Channel),
		fp_nl(Channel).

	fp_nl(StreamOrAlias) :-
		output_stream(StreamOrAlias, Channel),
		nl(Channel),
		reset_current_position(Channel).


	/*------------------------------------------------------------------*/

	known_current_position(Channel, Position) :-
		(	known_current_position_(Channel, Position)
		->	true
		;	Position = 1
		).


	/*------------------------------------------------------------------*/

	set_current_position(Channel, Position) :-
		retractall(known_current_position_(Channel, _)),
		assertz(known_current_position_(Channel, Position)).


	/*------------------------------------------------------------------*/

	reset_current_position :-
		current_output(Channel),
		reset_current_position(Channel).

	reset_current_position(Channel) :-
		set_current_position(Channel, 1).


	/*------------------------------------------------------------------*/

	initialize_output_position_info :-
		reset_current_position.


	/*------------------------------------------------------------------*/

	pos(Column) :-
		pos(Column, _).

	pos(ColumnIn, Newline) :-
		(ColumnIn < 1 -> Column = 1; Column = ColumnIn),
		current_column(P),
		PositionDifference is Column - P,
		(	PositionDifference < 0
		->	fp_nl,
			Newline = yes,
			Pad is Column - 1
		;	Pad = PositionDifference,
			Newline = no
		),
		fp_tab(Pad).


	/*------------------------------------------------------------------*/

	adjusted_pos(Column0, Column1) :-
		adjusted_pos(Column0, 0, Column1).

	adjusted_pos(Column0, Add, Column1) :-
		current_column(P),
		Ncol is P + Add,
		(	(Ncol < Column0; Ncol > 70)
		->	Column1 = Column0
		;	Column1 = Ncol
		).


	/*------------------------------------------------------------------*/

	current_column(Col) :-
		current_output(Stream),
		line_position(Stream, Col).


	/*------------------------------------------------------------------*/

	current_line(Line) :-
		current_output(Stream),
		{line_count(Stream, Line)}.


	/*------------------------------------------------------------------*/

	line_position(C, P) :-
		known_current_position(C, P).


	/*------------------------------------------------------------------*/

	writeseqnl([]) :- nl.
	writeseqnl([H|T]) :-
		write(H),
		writeseqnl(T).

:- end_object.
