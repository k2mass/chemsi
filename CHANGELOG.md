# Changelog

All notable changes to this package are documented here. The format follows
[Keep a Changelog](https://keepachangelog.com/en/1.1.0/), and the package
follows [semantic versioning](https://semver.org/).

## [7.0] - 2026-12-14

### Changed
- **Compounds are numbered in the order the text first mentions them**
  (`numbering=mention`, the new default): `\cmpd`, `\cmpds`, a scheme or the
  compound environment itself, whichever comes first. In a thesis the results
  chapter decides the numbers and the experimental part follows them. Series,
  family and forced numbers are carried in the `.aux` file, so the numbers
  are final from the second run on; a rerun message says when they changed.
  The behaviour of earlier versions is still there as `numbering=auto`.
- Family members are lettered in the order of first mention.

### Added
- **Compound numbers in drawings.** `TMP1`, `TMP2` … written in a PDF drawing
  are covered and replaced by the current compound numbers. The new script
  `siproc-tmp.lua` (run with `texlua`, part of every TeX distribution) finds
  the placeholders and writes `siproc-placeholders.tex` next to the drawings;
  with `--shell-escape` the package runs it by itself. A drawing changed after
  the scan is detected by its checksum and left alone with a warning.
  In a compound's own image TMP1 is the compound; `replace={...}` in
  `compound` and `procedure`, and the new `\cmpdgraphics`, map placeholders
  to compounds. Keys `placeholders` and `placeholdersize`.
- `\declarecompound[keys]{key}` for numbered compounds without an
  experimental entry (commercial starting materials and the like).
- A `\cmpd` key that never appears in a compound environment or a
  `\declarecompound` is reported at the end of the run (a typo would
  otherwise quietly take a number).
- `\cmpd` and `\cmpds` in section titles: reading the table of contents is not
  a mention, and PDF bookmarks show the numbers instead of the keys.
- The package now loads `color` (for covering the placeholders).

## [6.2] - 2026-12-13

### Added
- `hcount` and `ccount` keys: the expected 1H integral sum and the expected
  number of 13C signals. For exchangeable protons (MeOH-d4, D2O) and for
  rotamers, where the molecular formula is not the right yardstick. The
  number still has to match, so the check keeps working; `none` switches it
  off. Both work with or without `formula`.

### Changed
- The 1H and 13C count checks now also run when no `formula` is given, as
  long as `hcount` or `ccount` is.
- `equiv` and `showequiv` now also print the equivalents of a reagent given
  as an absolute amount (mg, g, mL, mmol), worked out from the limiting
  reagent. Until now they only repeated an equivalent number that was typed
  in, so a reagent weighed in never showed its equivalents. New key
  `equivdigits` (default 2) sets the decimals.

## [6.1] - 2026-12-12

### Added
- `appendix` as a second name for the `si` series, for theses where that
  series is the appendix rather than a supporting information file. With
  `siformat={A#1}` it prints A1, A2, A3 ...

## [6.0] - 2026-12-12

### Changed
- **Numbering is now automatic by default.** The first argument of the
  `compound` environment is a key of your own and the package hands out the
  numbers; `numbering=manual` restores the previous behaviour, where that
  argument was printed as it stood.
- Structure images are therefore looked up as `images/<key>.pdf`.
- The sample document uses keys throughout.

## [5.3] - 2026-12-12

### Added
- Families of compounds: `family=<name>` makes a set of compounds share one
  number of the series and be lettered 3a, 3b, 3c … in the order they appear.
  A family keeps its number, so a member added later continues the letters
  instead of starting a new number.
- `\cmpds{key1, key2, ...}` refers to several compounds at once, sorted by the
  numbers the package handed out and with consecutive ones collapsed into
  ranges: `1-3, 5-7`, `3a-c, 3g`, `6a-b, 7f-g`. The order they are typed in
  makes no difference. `rangemin` sets the shortest run written as a range.

## [5.2] - 2026-12-12

### Added
- Automatic compound numbering in two independent series: `numbering=auto`
  turns the first argument of the `compound` environment into a key of your
  own and hands out the numbers in order of appearance — 1, 2, 3 … for the
  main series and S1, S2, S3 … for compounds marked with the key `si`.
  `numberformat` and `siformat` set how each series is printed, `numberfrom`
  and `sifrom` where each one starts, and `number=` forces a single compound
  to a number of its own without disturbing either count.
- `\cmpd` now resolves through `\ref`, so a compound can be referred to before
  it is defined.

## [5.0] - 2026-12-12

First public release.

### Added
- `compound` environment: heading, automatic structure image, procedure text
  wrapped around the structure, and data lines collected below it.
- `procedure` environment with `\procref` cross-references.
- Amounts and yields computed from molecular formulas: `\reagent`, `\yield`,
  with densities (`d=`), solution molarities (`c=`), mol% and equivalents.
- `\HRMS`: the ion formula and the exact *m/z* are built from the neutral
  formula and the ion type; monoisotopic masses for 62 elements.
- `\EA`: calculated percentages from the formula, measured values checked
  against `ealimit`.
- `\HPLC`: enantiomeric excess computed from the peak areas.
- Automatic formatting of NMR data (italic *J*, subscripted couplings, en
  dashes, minus signs, solvent subscripts) and of compound names.
- `\nmrline`: a complete NMR line pasted from the spectrometer software is
  split into nucleus, frequency, solvent and data by the package.
- Consistency checks against the molecular formula: `1H` integral sum, number
  of `13C` signals, decreasing shifts, calculated *m/z*, ppm deviation.
- `\chem`, `\cname`, `\cmpd` for running text.
- Large structures are centred above the procedure automatically.
