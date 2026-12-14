# siproc

> **Written with AI assistance.** This package was developed with Claude Opus 5
> (Anthropic). Every example in `si-sample.tex` compiles and every number it
> computes has been verified against an independent calculation, but check the
> output against your own data before you rely on it in a publication.

A LaTeX package for typesetting the experimental section of a thesis or a
Supporting Information file with as little manual editing as possible.

You give the structure image, the molecular formula, the amounts you weighed
in and the data as your instrument prints them. The package does the
formatting, the arithmetic and a set of consistency checks.

![A compound entry produced by siproc](doc/example.png)

## What it does for you

* **Structure on the left, procedure wrapped around it.** The image is looked
  up automatically as `images/<key>.pdf`, so naming your ChemDraw exports
  after the compounds is all it takes. A structure too large to
  sit beside the text is centred above it instead.
* **Amounts and yields are computed** from the molecular formulas, so you type
  `1.2` and get `(240 mg, 1.10 mmol)`. Densities and solution molarities give
  volumes, and `showequiv` adds the equivalents of every reagent, worked out
  from the limiting one.
* **NMR data are formatted as you paste them.** `J` becomes italic, `J_{CF}`
  becomes a subscript, `7.30-7.25` becomes an en dash, `8.5Hz` becomes
  `8.5 Hz`, `CDCl3` and `DMSO-d6` get their subscripts. A whole line copied
  from MestReNova or TopSpin can be dropped in with `\nmrline`.
* **HRMS is built from the neutral formula.** You give `C13H10BrNO` and the ion
  type; the package writes `[M + H]⁺ calcd for C13H11BrNO⁺ 276.0019` and works
  out the exact mass itself.
* **Elemental analysis percentages are computed** from the formula; you only
  type what you measured.
* **The compound numbers are handed out by the package**, in two
  independent series: 1, 2, 3 … for the compounds of the thesis chapters or
  the paper, and S1, S2, S3 … (or A1, A2, A3 …) for those that only appear in
  the appendix or the supporting information. Compounds that belong together
  share a number and are lettered 3a, 3b, 3c. You refer to a compound by a
  name of your own — `peg2-azide` — so inserting one later renumbers
  everything and renames nothing, families included.
* **Numbers follow your text.** A compound gets its number where the text
  first mentions it — in a thesis that is the results chapter — and the
  experimental part uses the same numbers, whatever order its entries are in.
* **References collapse into ranges by themselves**: `\cmpds` turns a list of
  compounds into `1–3, 5–7` or `3a–c, 3g`, in the right order whatever order
  you typed them in.
* **Numbers in your drawings, too.** Write `TMP1`, `TMP2` … under the
  structures in ChemDraw, export as PDF, and the package covers them with the
  current compound numbers — the drawings never have to be touched again when
  the numbering changes.
* **Consistency checks** run on every compound and write to the `.log` only:
  the `1H` integrals are added up and compared with the formula, the number of
  `13C` signals is compared with the carbon count, every peak list is checked
  for decreasing shifts, a calculated *m/z* you supply is checked against the
  formula, and found values are checked against the ppm and EA limits. Where
  the formula is not the right yardstick — NH and OH protons that exchanged in
  MeOH-d4, `13C` signals doubled by rotamers — `hcount` and `ccount` say what
  is really there, and the check goes on working against that number.

Nothing in the output depends on a particular journal: every label and every
line format can be redefined with a key.

## Installation

Copy `siproc.sty` next to your `.tex` file. That is all it needs.
If you want compound numbers in your drawings, copy `siproc-tmp.lua` next to
it as well (see [Compound numbers in drawings](#compound-numbers-in-drawings)).

For a permanent installation put them in your local texmf tree, e.g.
`~/texmf/tex/latex/siproc/`, and run `texhash`.

On Overleaf, upload `siproc.sty` (and `siproc-tmp.lua`) into the project.

### Requirements

* **pdfLaTeX.** Classic `latex` + `dvips` works too, with `.eps` images.
  LuaLaTeX and XeLaTeX compile as well.
* Packages: `graphicx`, `wrapstuff`, `needspace` — all part of a current TeX
  distribution. `wrapstuff` needs TeX Live 2022 or newer (Overleaf, MiKTeX and
  TeX Live all carry it).
* Structure images as PDF (best), PNG or JPEG. Numbers in drawings need PDF.

## Quick start

```latex
\documentclass[11pt,a4paper]{article}
\usepackage[T1]{fontenc}
\usepackage{siproc}
\usepackage[hidelinks]{hyperref}   % optional, makes \cmpd and \procref links

\begin{document}

\begin{procedure}{A}{Amide coupling with EDC/HOBt}
To a solution of the carboxylic acid (1.0~equiv) in dry \chem{CH2Cl2} ...
\end{procedure}

\begin{compound}[formula=C13H10BrNO]{bromoanilide}{4-Bromo-N-phenylbenzamide}
Following \procref{A}, 4-bromobenzoic acid \reagent{C7H5BrO2}{1.00 mmol} and
aniline \reagent[d=1.022]{C6H7N}{1.1} in \chem{CH2Cl2} (5~mL) gave
\cmpd{bromoanilide} as a white solid \yield{235}.
\Rf{0.32}{hexane/EtOAc 4:1}
\MP{203-205}
\HNMR{400}{DMSO-d6}{10.27 (s, 1H), 7.91 (d, J = 8.6 Hz, 2H), 7.77 (d, J = 7.8 Hz, 2H), 7.74 (d, J = 8.6 Hz, 2H), 7.36 (t, J = 7.9 Hz, 2H), 7.11 (t, J = 7.4 Hz, 1H)}
\CNMR{101}{DMSO-d6}{164.6, 139.0, 134.1, 131.4, 129.8, 128.7, 125.2, 123.9, 120.5}
\HRMS{}{}{276.0022}
\EA{C 56.40, H 3.71, N 5.01}
\end{compound}

\end{document}
```

With `images/bromoanilide.pdf` present this produces the entry shown at the
top of this page — the compound is numbered **1** because it is the first one
in the document — with the structure on the left, the procedure wrapped around
it, and below it

> *R*<sub>f</sub> = 0.32 (hexane/EtOAc 4:1).
> mp 203–205 °C.
> <sup>1</sup>H NMR (400 MHz, DMSO-*d*<sub>6</sub>) δ 10.27 (s, 1H), …
> HRMS (ESI) *m/z*: [M + H]<sup>+</sup> calcd for C<sub>13</sub>H<sub>11</sub>BrNO<sup>+</sup> 276.0019; found 276.0022.
> Anal. Calcd for C<sub>13</sub>H<sub>10</sub>BrNO: C, 56.55; H, 3.65; N, 5.07. Found: C, 56.40; H, 3.71; N, 5.01.

`si-sample.tex` in this repository is a complete document with thirteen worked
examples and a reference table of every command; `si-sample.pdf` is the
typeset result.

## Numbering

The first argument of `compound` is **a key of your own**, not a number: the
package hands out the numbers itself, **in the order the text first mentions
the compounds**. Mention one more in the middle and everything after it
renumbers, while your text keeps referring to the same names.

There are **two independent series**: the main one for the compounds of the
paper or the thesis chapters, and a second one for those that only appear in
the supporting information or the appendix.

```latex
\begin{compound}[formula=C13H10BrNO]{bromoanilide}{4-Bromo-N-phenylbenzamide}
...                                       % heading: ... (1)
\end{compound}

\begin{compound}[si, formula=C4H9N3O2]{peg2-azide}{2-(2-Azidoethoxy)ethanol}
The azide \cmpd{peg2-azide} ...          % heading: ... (S1)
\end{compound}
```

The two counts never interfere: main gives 1, 2, 3 …, SI gives S1, S2, S3 …,
whatever order the compounds come in. `\cmpd{peg2-azide}` prints **S1**
anywhere in the document — including before the compound itself, once LaTeX
has run twice. The structure is looked up as `images/peg2-azide.pdf`, so
inserting a compound in the middle of a scheme renames no file and invalidates
no cross-reference.

| key | |
|---|---|
| `si`, `appendix` | put this compound in the second series (two names for the same thing; `main` is the default) |
| `numberformat={#1}`, `siformat={S#1}` | how each series is printed; `#1` is the bare count |
| `numberfrom=5`, `sifrom=10` | where each series starts |
| `number=12a` | give one compound a number of its own; neither count is disturbed |

The counters behind the two series are `siproccompound` and
`siproccompoundsi`, so `\setcounter` works on them too.

### Numbered where first mentioned

In a thesis the results chapter talks about the compounds long before the
experimental part describes them, and they are numbered in the order the
discussion brings them up. That is what the package does: a compound gets its
number at its first mention anywhere — `\cmpd`, `\cmpds`, a scheme (see
[below](#compound-numbers-in-drawings)) or its own `compound` environment,
whichever comes first.

```latex
\chapter{Results}
The ketone \cmpd{ketone} was reduced to \cmpd{alcohol}, then ...    % 1, 2

\chapter{Experimental}
\begin{compound}[formula=C8H10O]{alcohol}{1-Phenylethanol}    % heading: (2)
...
\begin{compound}[formula=C8H8O]{ketone}{Acetophenone}         % heading: (1)
```

Whether a compound is in the SI series or in a family is said in its
environment, which comes later; the package keeps that in the `.aux` file, so
from the second LaTeX run on, the numbers are right. When they change, the log
says *Compound numbers have changed. Rerun to get them right.*

A compound that is numbered but has no experimental part of its own — a
commercial starting material in a scheme, say — is declared once, so the
package knows it is not a typo:

```latex
\declarecompound{benzaldehyde}          % in the preamble or anywhere
\declarecompound[si]{peg2-chloride}     % with the same keys as compound
```

A `\cmpd` whose key never turns up in a `compound` environment or a
`\declarecompound` is reported at the end of the run, because a typo would
otherwise quietly take a number. A `\cmpd` in a chapter or section title is
safe: the table of contents does not count as a mention, and PDF bookmarks
show the number.

| `numbering=` | |
|---|---|
| `mention` | the default: in the order of first mention |
| `auto` | in the order of the `compound` environments (until version 6) |
| `manual` | no numbering: the first argument is printed as it stands |

**In a thesis** the second series is usually the appendix, and A1, A2, A3 reads
better than S1, S2, S3:

```latex
\siprocsetup{siformat={A#1}}
...
\begin{compound}[appendix, formula=...]{helper}{An appendix-only compound}
```

### Families: 3a, 3b, 3c

Compounds that belong together take one number of the series and are lettered
in the order they are first mentioned:

```latex
\begin{compound}[family=anilides]{anilide-h}{N-Phenylbenzamide}      % -> 3a
\begin{compound}[family=anilides]{anilide-me}{4-Methyl-N-phenyl...}  % -> 3b
```

The family takes one number of the series at its first member, so a member you
add much later still becomes `3c` instead of starting a new number. The number
itself is not fixed: it is handed out in the order of first mention, so if
you mention a new plain compound before the anilides, they shift from `3a, 3b`
to `4a, 4b` on the next run, and every `\cmpd`/`\cmpds` reference to them
follows.

### Referring to several at once

`\cmpds{...}` prints a list of compounds sorted and with consecutive ones
collapsed into ranges:

| you write | you get |
|---|---|
| `\cmpds{c1, c2, c3}` | 1–3 |
| `\cmpds{c1, c2, c3, c5, c6, c7}` | 1–3, 5–7 |
| `\cmpds{f3a, f3b}` | 3a–b |
| `\cmpds{f3a, f3b, f3c, f3g}` | 3a–c, 3g |
| `\cmpds{f6a, f6b, f7f, f7g}` | 6a–b, 7f–g |
| `\cmpds{a, b, d, f}` | 1–2, 4, 6 |

The order you type them in makes no difference — the package sorts by the
numbers it handed out, main series before SI series. `rangemin=3` would leave
pairs as `3a, 3b` instead of `3a–b`.

## Compound numbers in drawings

TeX cannot look inside a PDF image, so a small helper finds the places once.
It runs with `texlua`, which comes with every TeX distribution (TeX Live,
MiKTeX, MacTeX), so there is nothing to install.

1. In ChemDraw (or anything else that writes PDF), write **`TMP1`**,
   **`TMP2`** … as ordinary text where the compound numbers should go —
   the size and place you want the numbers to have — and export as PDF.
2. Run once, in the folder of your `.tex` file:

   ```
   texlua siproc-tmp.lua images
   ```

   It writes `images/siproc-placeholders.tex` with the place of every
   placeholder in every PDF of the folder.
3. Compile. Each placeholder is covered and the current compound number is
   printed there, in bold, at the size the placeholder had.

In a compound's own structure image, `TMP1` is the compound itself — no
further input needed. Other drawings say which compound goes where, in the
order TMP1, TMP2, TMP3 …:

```latex
\begin{figure}
  \cmpdgraphics[width=\linewidth]{scheme1}{ketone, alcohol, ester}
  \caption{...}
\end{figure}

\begin{compound}[replace={boc-amine, peptide}]{peptide}{...}  % its image shows two compounds
\begin{procedure}[image=gp-c, replace={boronic-acid}]{C}{...}
```

`\cmpdgraphics` takes the same options as `\includegraphics`. Placeholders in
a scheme count as mentions, so a scheme at the start of the results chapter
numbers its compounds in the order TMP1, TMP2, TMP3.

Run the script again after you change a drawing — the package notices (it
keeps a checksum of every PDF) and leaves the old placeholders alone with a
warning until you do. **With `--shell-escape` it runs the script by itself**,
so then there is nothing to remember. The index file belongs to the project:
commit or upload it together with the drawings (on Overleaf, where you cannot
run commands, either upload it or turn on shell escape).

| key | default | |
|---|---|---|
| `replace={...}` | — | compounds for TMP1, TMP2 … in the image of a `compound` or `procedure` |
| `placeholdersize` | `drawing` | `drawing`: the number is as tall as the placeholder was; `text`: at the size of the text |
| `placeholders` | `true` | `false` leaves every placeholder as it is |

A placeholder with no compound, or a compound for a placeholder the drawing
does not have, is reported in the log. Placeholders need PDF drawings; in
PNG, JPEG or EPS there is no text to find. The placeholder text itself stays
inside the drawing, under the cover: it is invisible, but a text search in
the final PDF still finds it.

## Commands

### Environments

| | |
|---|---|
| `\begin{compound}[keys]{number}{name}` | one compound: heading, structure image, procedure, data |
| `\begin{procedure}[keys]{letter}{title}` | a general procedure, referred to with `\procref` |

### Data lines

The full stops and semicolons between data lines are added by the package —
do not type them.

| | |
|---|---|
| `\HNMR[extra]{MHz}{solvent}{data}` | also `\CNMR`, `\FNMR`, `\PNMR` |
| `\NMR[extra]{nucleus}{MHz}{solvent}{data}` | any nucleus, e.g. `{11B}`, `{29Si}`, `{13C{1H}}` |
| `\nmrline{whole line}` | the line as the spectrometer software prints it |
| `\HRMS[ion]{formula}{calcd}{found}` | empty formula = the compound's `formula=`; empty `calcd` = computed |
| `\EA[formula]{found}` | calculated percentages come from the formula |
| `\HPLC[keys]{column}{eluent}{flow}{nm}{tR1}{tR2}` | `areas={98,2}` gives the ee and marks the major peak |
| `\Rf{value}{eluent}` | |
| `\MP[note]{range}` | |
| `\IR[method]{bands}` | |
| `\alphaD[temp]{value}{c}{solvent}` | |
| `\known[\cite{...}]` | "The spectroscopic data are in accordance with …" |
| `\dataline{free text}` | anything else, formatted like the other lines |

### Amounts

| | |
|---|---|
| `\reagent[keys]{formula or M}{amount}` | `(201 mg, 1.00 mmol)` |
| `\yield[keys]{mass}` | `(235 mg, 0.851 mmol, 85%)` |
| `\yield*{mass}` | `85%` |

The amount may be `1.00 mmol`, `201 mg`, `1.2 g`, `0.10 mL`, `5 mol\%` or a
plain number, which means equivalents. **The first absolute amount in a
compound is the limiting reagent**; if it is not mentioned first, set the scale
with `\begin{compound}[mmol=1.00]`.

Keys of `\reagent`: `d=` density in g/mL (prints a volume), `c=` molarity
(prints the volume of a solution), `M=` molar mass given by hand, `equiv`
(print the equivalents), `parens=false`.
Keys of `\yield`: `ratio=` product per limiting reagent (use `ratio=0.5` for a
homocoupling), `formula=`, `M=`, `parens=false`.

### In running text

| | |
|---|---|
| `\cmpd{bromoanilide}` | the compound number in bold, linked |
| `\cmpds{key1, key2, ...}` | several of them, sorted and collapsed into ranges |
| `\cmpdgraphics[opts]{file}{key1, key2, ...}` | a drawing with its TMP1, TMP2 … replaced by compound numbers |
| `\declarecompound[keys]{key}` | a numbered compound without an experimental entry |
| `\procref{A}` | "General Procedure A", linked |
| `\chem{CH2Cl2}` | a formula with its subscripts |
| `\cname{tert-butyl N-benzylcarbamate}` | a name with its italics |

## Keys

Set them for the whole document with `\siprocsetup{...}`, for one compound in
the optional argument of the environment, or as package options.

| key | default | |
|---|---|---|
| `formula` | — | molecular formula of the compound; drives `\yield`, `\HRMS`, `\EA` and the checks |
| `hcount` | from `formula` | what the `1H` integrals should add up to; `none` switches that check off |
| `ccount` | from `formula` | how many `13C` signals there should be; `none` switches that check off |
| `image` | the compound number | other file name, or `none` |
| `imagedir` | `images/` | where the structures live |
| `imagewidth`, `imageheight` | `0.32\linewidth`, `5.5cm` | bounds of a wrapped structure |
| `place` | `auto` | `wrap` or `above` to decide by hand |
| `minscale` | `0.75` | below this shrink factor a structure goes above the text |
| `side` | `left` | `right` puts the structure on the right |
| `bigheight` | `0.4\textheight` | bound for a structure above the text |
| `data` | `lines` | `runin` puts all data in one paragraph |
| `databelow` | `true` | start the data below the structure |
| `autoname` | `true` | italicise *N*-, *tert*-, (*E*)-, 1*H*- … in names |
| `toc` | `false` | list the compounds in the table of contents |
| `mmol` | — | the scale, when the limiting reagent is not mentioned first |
| `showequiv`, `parens` | `false`, `true` | print the equivalents of every reagent; parentheses around the amounts |
| `ion`, `ionization` | `M+H`, `ESI` | defaults for `\HRMS` |
| `checks` | `true` | the consistency checks |
| `ppmlimit`, `ealimit` | `5`, `0.4` | when to complain about a deviation |
| `mzdigits`, `massdigits`, `voldigits`, `moldigits`, `yielddigits`, `eedigits`, `equivdigits` | `4`, `3`, `2`, `3`, `0`, `0`, `2` | digits and significant figures |
| `missing` | `box` | `none` leaves no placeholder for a missing image |
| `labelprefix` | `cmpd:` | prefix of the generated `\label`s |
| `heading`, `hrmsformat`, `procname`, `mplabel`, `knowntext` | — | redefine any label or line format |

The package header in `siproc.sty` documents every key and command in full.

## What the checks report

Everything below goes to the `.log` and to the terminal. The typeset text is
never changed by a check.

```
Package siproc Warning: Compound '12': the 1H integrals add up to 11 H,
(siproc)                but C16H13NO has 13 H.
Package siproc Warning: Compound '12': 17 13C signals are listed, but
(siproc)                C16H13NO has only 16 C.
Package siproc Warning: Compound '12': in the 13C NMR data 141.2 is listed
(siproc)                after 139, so the shifts do not decrease steadily.
Package siproc Warning: Compound '12': found and calculated m/z differ by
(siproc)                29.1 ppm (> 5 ppm).
```

Exchangeable protons you left out are a normal reason for the first one, so
the checks are advice, not errors.

### When the formula is not the right yardstick

Two situations come up constantly and the formula cannot know about either:
the NH and OH protons exchange in MeOH-d4 or D2O and never reach the
integrals, and rotamers double or triple some of the `13C` signals. Give the
number you actually have and the warning goes away:

```latex
\begin{compound}[formula=C13H23N3O2, hcount=21]{12}{...}   % 2 NH not observed
\begin{compound}[formula=C18H26N2O5, ccount=24]{13}{...}   % rotamers
```

This is not the same as switching the check off: the number still has to
match, so if you edit the peak list later and the count changes, the warning
comes back. `hcount=none` and `ccount=none` do switch that one check off for
the compound, and both keys also work without `formula`.

## Licence

LaTeX Project Public License 1.3c or later — see [LICENSE](LICENSE).

## Contributing

Issues and pull requests are welcome. If you report a problem, please attach a
minimal `.tex` file that shows it, together with the `.log`.
