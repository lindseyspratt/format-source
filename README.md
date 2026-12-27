# format-source
Format Prolog or Logtalk source files

## Formatting

With `format/loader.lgt` loaded, use the same predicate for both languages.

```logtalk
?- format_prolog::format_prolog('example.lgt', 'formatted.lgt').
```

The input extension selects the operator definitions. Logtalk files
(`.lgt` and `.logtalk` on XVMPL) use the standard Logtalk operators.
Other files use the backend Prolog operators. Source declarations take
precedence in both cases. Operators declared inside an object, category,
or protocol apply only within that entity.

The formatter uses `temp.pl` and `partial.pl` in the working directory.
Run it in a directory where those names are available.

## Tests

With XVMPL and Logtalk installed, place [dctg-logtalk](https://github.com/lindseyspratt/dctg-logtalk)
alongside this repository. Run both the formatter and lexer tests from the repository root with
`logtalk_tester -p xvm`. The formatter tests use a temporary directory for each input.
