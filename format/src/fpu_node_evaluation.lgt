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

	:- public(op_fixity/2).
	:- mode(op_fixity(+atom, -atom), zero_or_one).
	:- info(op_fixity/2, [
		comment is 'Map an operator specifier to prefix, infix, or postfix.',
		argnames is ['Specifier', 'Fixity']
	]).

	:- public(initialize_read_info/1).
	:- mode(initialize_read_info(+atom), one).
	:- info(initialize_read_info/1, [
		comment is 'Start a fresh formatting pass for Prolog or Logtalk.',
		argnames is ['Language']
	]).

	:- public(logtalk_source/0).
	:- mode(logtalk_source, zero_or_one).
	:- info(logtalk_source/0, [
		comment is 'The current formatting pass uses Logtalk operators.'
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
		comment is 'Clear the source language and all file and entity declarations.'
	]).

	:- private(logtalk_scope_/1).
	:- dynamic(logtalk_scope_/1).

	:- private(read_op_/5).
	:- dynamic(read_op_/5).

	:- private(read_operator_class_/4).
	:- dynamic(read_operator_class_/4).

	:- uses(list, [length/2, member/2, memberchk/2]).
	:- uses(fpu_string, [source_atom/2, literal_value/2]).

	%------------------------------------------------------------------

	^^(A, B) :- ::eval(A, B).


	%------------------------------------------------------------------

	initialize_read_info(Language) :-
		retract_read_info,
		(Language == logtalk -> assertz(logtalk_scope_(file)) ; true).

	retract_read_info :-
		retractall(logtalk_scope_(_)),
		retractall(read_op_(_, _, _, _, _)),
		retractall(read_operator_class_(_, _, _, _)).

	logtalk_source :-
		logtalk_scope_(_).

	% Logtalk entities do not nest. Keep the file declarations intact
	% while an entity overrides them, then discard only its local entries.
	declaration_scope(Scope) :-
		(logtalk_scope_(End), End \== file -> Scope = entity ; Scope = file).


	/*------------------------------------------------------------------*/

	eval_clause(T) :-
		T ^^ args( [Goal]),
		(	logtalk_scope_(Scope)
		->	Goal ^^ functor(Spelling),
			source_atom(Spelling, Functor),
			eval_logtalk_directive(Scope, Functor, Goal)
		;	eval_goal(Goal)
		).

	% Only a top-level directive can open or close an entity.
	eval_logtalk_directive(Scope, Functor, Goal) :-
		(	Scope == file, entity(Functor, MaxArity, End),
			Goal ^^ args([_|Rest]), length(Rest, N), N < MaxArity
		->	retract(logtalk_scope_(file)),
			assertz(logtalk_scope_(End))
		;	Scope \== file, Functor == Scope, Goal ^^ args([])
		->	retractall(read_op_(_, _, entity, _, _)),
			retractall(read_operator_class_(_, _, entity, _)),
			retract(logtalk_scope_(Scope)),
			assertz(logtalk_scope_(file))
		;	Scope \== file, scoped_declarations(Functor, Goal, Declarations)
		->	eval_declarations(Declarations)
		;	eval_goal(Goal)
		).

	entity(object, 5, end_object).
	entity(category, 4, end_category).
	entity(protocol, 2, end_protocol).

	scoped_declarations(Functor, Goal, Declarations) :-
		memberchk(Functor, [public, protected, private]),
		Goal ^^ args([Declarations]).
	scoped_declarations(Functor, Goal, Declarations) :-
		memberchk(Functor, [uses, use_module]),
		Goal ^^ args([_, Declarations]).

	% Look only for explicit op/3 declarations in a list or conjunction.
	% Predicate indicators and aliases need no evaluation.
	eval_declarations(Node) :-
		Node ^^ functor(Spelling),
		source_atom(Spelling, Functor),
		(	Functor == op, Node ^^ args([_, _, _])
		->	eval_op(Node)
		;	(Functor == '.' ; Functor == ','), Node ^^ args([First, Rest])
		->	eval_declarations(First),
			eval_declarations(Rest)
		;	true
		).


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
		op_fixity(Assoc, _),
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

	op_fixity(fx, prefix).
	op_fixity(fy, prefix).
	op_fixity(xfx, infix).
	op_fixity(xfy, infix).
	op_fixity(yfx, infix).
	op_fixity(xf, postfix).
	op_fixity(yf, postfix).

	read_op(Prec, Assoc, Op) :-
		read_op_(Op, _, entity, Prec, Assoc).
	read_op(Prec, Assoc, Op) :-
		read_op_(Op, Fixity, file, Prec, Assoc),
		\+ read_op_(Op, Fixity, entity, _, _).

	record_read_op(Prec, Assoc, Op) :-
		op_fixity(Assoc, Fixity),
		declaration_scope(Scope),
		retractall(read_op_(Op, Fixity, Scope, _, _)),
		assertz(read_op_(Op, Fixity, Scope, Prec, Assoc)).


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
		read_operator_class_(Op, Context, entity, Class).
	read_operator_class(Op, Context, Class) :-
		read_operator_class_(Op, Context, file, Class),
		\+ read_operator_class_(Op, Context, entity, _).

	record_read_operator_class(Op, Context, Class) :-
		declaration_scope(Scope),
		retractall(read_operator_class_(Op, Context, Scope, _)),
		assertz(read_operator_class_(Op, Context, Scope, Class)).

:- end_object.
