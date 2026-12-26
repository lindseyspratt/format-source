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


:- object(fp_comment).

	:- info([
		version is 1:0:0,
		author is 'Lindsey Spratt',
		date is 2022-02-22,
		comment is 'DCTG for a Prolog comment for format-prolog system.'
	]).

	:- public(commentDCTG/3).
	:- mode(commentDCTG(-term, +list, -list), one).
	:- info(commentDCTG/3, [
		comment is 'Parse ``Tokens`` as a Prolog comment to create the annotated abstract syntax tree ``Tree``.',
		argnames is ['Tree', 'Tokens', 'Remainder']
	]).
	
	:- uses(fpu_display, [display_comment/3]).
	:- uses(fpu_display_item, [display_line_comment/2]).
	:- uses(fp_comment_body, [comment_bodyDCTG/4, comment_startDCTG/5, comment_endDCTG/4, comment_body_wlsDCTG/4]).
	:- uses(list, [memberchk/2]).

	/*------------------------------------------------------------------*/
	/* A comment has one of two forms, as indicated by comment_start.  It 
	   either begins with a / * and ends with a * / or it begins with a % 
	   and ends with a newline or the end of the file.
	   */

	% Block delimiters in a line comment must stay literal, even past
	% the right margin. Keep the original tokens through the end of line.
	comment ::=
		comment_start(_, nl),
		line_items(Items),
		{	memberchk(t("*/"), Items)
		;	memberchk(t("/*"), Items)
		},
		!
	 <:> display(Col) ::-
			display_line_comment(Col, Items).

	comment ::=
		comment_start(Start, End),
		comment_body_wls(End),
		!,
		comment_body(End) ^^ B
	 <:> display(Col) ::-
			display_comment(Col, Start, B).

	line_items([]) ::=
		comment_end(nl),
		!.

	line_items([Item|Items]) ::=
		[Item],
		line_items(Items).

:- end_object.
