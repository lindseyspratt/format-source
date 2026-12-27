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

	:- uses(list, [member/2, memberchk/2]).
	:- uses(fpu_string, [source_atom/2, literal_value/2]).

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
		eval_conj(Conj, [], _).

	eval_conj(Conj, Bindings0, Bindings) :-
		Conj ^^ args(Args),
		(	Args =  [First, Second]
		->	eval_goal(First, Bindings0, Bindings1),
			eval_goal(Second, Bindings1, Bindings)
		;	[Goal] = Args,
			eval_goal(Goal, Bindings0, Bindings)
		).


	/*------------------------------------------------------------------*/

	eval_goal(Goal) :-
		eval_goal(Goal, [], _).

	% Carry simple literal bindings only within this directive. Never
	% execute source goals to discover operator names.
	eval_goal(Goal, Bindings0, Bindings) :-
		Goal ^^ functor(Spelling),
		source_atom(Spelling, Functor),
		(	Functor == (','), Goal ^^ args([_, _])
		->	eval_conj(Goal, Bindings0, Bindings)
		;	Functor == (=), Goal ^^ args([Left, Right]),
			(	literal_binding(Left, Right, Bindings0, Binding)
			;	literal_binding(Right, Left, Bindings0, Binding)
			)
		->	Bindings = [Binding|Bindings0]
		;	Functor == op, Goal ^^ args([_, _, _])
		->	Bindings = Bindings0,
			eval_op(Goal, Bindings)
		;	Functor == opclass, Goal ^^ args([_, _, _])
		->	Bindings = Bindings0,
			eval_opclass(Goal, Bindings)
		;	Bindings = Bindings0
		).

	literal_binding(Variable, Term, Bindings, Name-Value) :-
		Variable ^^ args([]),
		Variable ^^ functor(Name),
		Name \== '_',
		literal_value(Name, Var),
		var(Var),
		directive_value(Term, Bindings, Value),
		ground(Value).

	% Decode arguments as data so quoted functors, canonical list cells
	% and compound class names keep their argument structure.
	directive_value(Node, Bindings, Value) :-
		Node ^^ functor(Spelling),
		(	Node ^^ args([First|Rest])
		->	source_atom(Spelling, Functor),
			directive_values([First|Rest], Bindings, Args),
			Value =.. [Functor|Args]
		;	compound(Spelling)
		->	% The comment directive grammar already builds disjunction(N).
			Value = Spelling
		;	literal_value(Spelling, Literal),
			(	var(Literal), memberchk(Spelling-Bound, Bindings)
			->	Value = Bound
			;	Value = Literal
			)
		).

	directive_values([], _, []).
	directive_values([Node|Nodes], Bindings, [Value|Values]) :-
		directive_value(Node, Bindings, Value),
		directive_values(Nodes, Bindings, Values).


	/*------------------------------------------------------------------*/

	eval_op(OpGoal) :-
		eval_op(OpGoal, []).

	eval_op(OpGoal, Bindings) :-
		OpGoal ^^ args(Args),
		directive_values(Args, Bindings, [Prec, Assoc, Names]),
		integer(Prec),
		Prec >= 0, Prec =< 1200,
		atom(Assoc),
		memberchk(Assoc, [fx, fy, xf, yf, xfx, xfy, yfx]),
		(	atom(Names), Names \== []
		->	record_read_op(Prec, Assoc, Names)
		;	valid_operator_names(Names),
			% No partial registration when a name depends on a runtime goal.
			(	ground(Names)
			->	forall(member(Name, Names), record_read_op(Prec, Assoc, Name))
			;	true
			)
		).

	valid_operator_names(Names) :-
		var(Names),
		!.
	valid_operator_names([]).
	valid_operator_names([Name|Names]) :-
		(var(Name); atom(Name)),
		valid_operator_names(Names).


	/*------------------------------------------------------------------*/

	read_op(Prec, Assoc, Op) :-
		read_op_(Prec, Assoc, Op).


	/*------------------------------------------------------------------*/

	record_read_op(Prec, Assoc, Op) :-
		retractall(read_op_(_, Assoc, Op)),
		assertz(read_op_(Prec, Assoc, Op)).


	/*------------------------------------------------------------------*/

	eval_opclass(OpclassGoal) :-
		eval_opclass(OpclassGoal, []).

	eval_opclass(OpclassGoal, Bindings) :-
		OpclassGoal ^^ args(Args),
		directive_values(Args, Bindings, [Op, Context, Class]),
		atom(Op),
		atom(Context),
		ground(Class),
		memberchk(Class, [neck, conjunction, disjunction(1), disjunction(2), dependent_clause, general]),
		record_read_operator_class(Op, Context, Class).


	/*------------------------------------------------------------------*/

	read_operator_class(Op, Context, Class) :-
		read_operator_class_(Op, Context, Class).


	/*------------------------------------------------------------------*/

	record_read_operator_class(Op, Context, Class) :-
		retractall(read_operator_class_(Op, Context, _)),
		assertz(read_operator_class_(Op, Context, Class)).

:- end_object.
