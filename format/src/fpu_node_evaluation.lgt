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


:- object(fpu_node_evaluation,
	imports([dctg_evaluate])).

	:- info([
		version is 1:0:0,
		author is 'Lindsey Spratt',
		date is 2022-02-25,
		comment is 'Utilities for handling format-specific operator information at format-time in the annotated abstract syntax tree for format prolog system.'
	]).

	:- public(eval_clause/1).
	:- mode(eval_clause(+term), one).
	:- info(eval_clause/1, [
		comment is 'Evaluates annotated abstract syntax tree ``Clause``.',
		argnames is ['Clause']
	]).

	:- public(eval_conj/1).
	:- mode(eval_conj(+term), one).
	:- info(eval_conj/1, [
		comment is 'Evaluates annotated abstract syntax tree ``Conjunction``.',
		argnames is ['Conjunction']
	]).

	:- public(eval_goal/1).
	:- mode(eval_goal(+term), one).
	:- info(eval_goal/1, [
		comment is 'Evaluates annotated abstract syntax tree ``Goal``.',
		argnames is ['Goal']
	]).

	:- public(eval_op/1).
	:- mode(eval_op(+term), zero_or_one).
	:- info(eval_op/1, [
		comment is 'Evaluates annotated abstract syntax tree ``Op``, recording the operator definition.',
		argnames is ['Op']
	]).

	:- public(eval_opclass/1).
	:- mode(eval_opclass(+term), zero_or_one).
	:- info(eval_opclass/1, [
		comment is 'Evaluates annotated abstract syntax tree ``OpClass``, recording the operator class.',
		argnames is ['OpClass']
	]).

	:- public(read_op/3).
	:- mode(read_op(?integer, ?atom, ?atom), zero_or_more).
	:- info(read_op/3, [
		comment is 'Unifies with the recorded fact ``Prec``, ``Assoc``, and ``Op`` for the operator.',
		argnames is ['Prec', 'Assoc', 'Op']
	]).

	:- public(read_operator_class/3).
	:- mode(read_operator_class(?atom, ?atom, ?term), zero_or_more).
	:- info(read_operator_class/3, [
		comment is 'Unifies with the recorded fact ``Op``, ``Context``, and ``Class`` for the operator class.',
		argnames is ['Op', 'Context', 'Class']
	]).

	:- public(retract_read_info/0).
	:- mode(retract_read_info, one).
	:- info(retract_read_info/0, [
		comment is '.'
	]).

	:- private(read_op_/3).
	:- dynamic(read_op_/3).

	:- private(read_operator_class_/3).
	:- dynamic(read_operator_class_/3).

	:- uses(list, [memberchk/2]).
	:- uses(fpu_string, [source_atom/2, atom_literal/2]).

	%------------------------------------------------------------------

	^^(A, B) :- ::eval(A, B).


	%------------------------------------------------------------------

	retract_read_info :-
		retractall(read_op_(_, _, _)),
		retractall(read_operator_class_(_, _, _)).


	/*------------------------------------------------------------------*/

	eval_clause(T) :-
		T ^^ args( [Goal]),
		eval_goal(Goal).


	/*------------------------------------------------------------------*/

	eval_conj(Conj) :-
		Conj ^^ args(Args),
		(	Args =  [First, Second]
		->	eval_goal(First),
			eval_goal(Second)
		;	[Goal] = Args,
			eval_goal(Goal)
		).


	/*------------------------------------------------------------------*/

	eval_goal(Goal) :-
		Goal ^^ functor(Spelling),
		source_atom(Spelling, Functor),
		% Only these name/arity pairs are formatter declarations.
		(	Functor == (','), Goal ^^ args([_, _])
		->	eval_conj(Goal)
		;	Functor == op, Goal ^^ args([_, _, _])
		->	eval_op(Goal)
		;	Functor == opclass, Goal ^^ args([_, _, _])
		->	eval_opclass(Goal)
		;	true
		).


	/*------------------------------------------------------------------*/

	eval_op(OpGoal) :-
		OpGoal ^^ args( [PrecNode, AssocNode, OpNode]),
		% The token tree stores even numeric literals as atoms.
		PrecNode ^^ functor(Literal),
		atom_codes(Literal, Codes),
		catch(number_codes(Prec, Codes), error(syntax_error(_), _), fail),
		integer(Prec),
		Prec >= 0, Prec =< 1200,
		atom_argument(AssocNode, Assoc),
		memberchk(Assoc, [fx, fy, xf, yf, xfx, xfy, yfx]),
		% Validate the whole list before recording any of its names.
		(	operator_list(OpNode, Names)
		->	true
		;	atom_argument(OpNode, Name),
			Names = [Name]
		),
		forall(list::member(Op, Names), record_read_op(Prec, Assoc, Op)).

	operator_list(Node, []) :-
		Node ^^ functor('[]'),
		!.
	operator_list(Node, [Name|Names]) :-
		Node ^^ functor('.'),
		Node ^^ args([Head, Tail]),
		atom_argument(Head, Name),
		operator_list(Tail, Names).

	atom_argument(Node, Name) :-
		\+ (Node ^^ args([_|_])),
		Node ^^ functor(Spelling),
		atom_literal(Spelling, Name).


	/*------------------------------------------------------------------*/

	read_op(Prec, Assoc, Op) :-
		read_op_(Prec, Assoc, Op).


	/*------------------------------------------------------------------*/

	record_read_op(Prec, Assoc, Op) :-
		retractall(read_op_(_, Assoc, Op)),
		assertz(read_op_(Prec, Assoc, Op)).


	/*------------------------------------------------------------------*/

	eval_opclass(OpclassGoal) :-
		OpclassGoal ^^ args( [OpNode, ContextNode, ClassNode]),
		atom_argument(OpNode, Op),
		ClassNode ^^ functor(ClassName),
		(	atom(ClassName)
		->	source_atom(ClassName, Class)
		;	Class = ClassName
		),
		memberchk(Class, [neck, conjunction, disjunction(1), disjunction(2), dependent_clause, general]),
		atom_argument(ContextNode, Context),
		record_read_operator_class(Op, Context, Class).


	/*------------------------------------------------------------------*/

	read_operator_class(Op, Context, Class) :-
		read_operator_class_(Op, Context, Class).


	/*------------------------------------------------------------------*/

	record_read_operator_class(Op, Context, Class) :-
		retractall(read_operator_class_(Op, Context, _)),
		assertz(read_operator_class_(Op, Context, Class)).

:- end_object.
