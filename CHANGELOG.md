# Changelog

All notable changes to this package are documented here. The format follows
[Keep a Changelog](https://keepachangelog.com/en/1.1.0/), and the package
follows [semantic versioning](https://semver.org/).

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
