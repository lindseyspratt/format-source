% SPDX-License-Identifier: MIT

:- if(current_logtalk_flag(prolog_dialect, xvm)).

	:- initialization((
		set_logtalk_flag(report, warnings),
		logtalk_load('../loader'),
		logtalk_load(reader(loader)),
		logtalk_load(timeout(loader)),
		logtalk_load(lgtunit(loader)),
		logtalk_load(tests, [hook(lgtunit)]),
		tests::run
	)).

:- else.

	:- initialization((write('(not applicable)'), nl)).

:- endif.
