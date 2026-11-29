% Source: thesis/src/uet-thesis.typ (layout) and the thesis-pdf skill's format-rules.md (rules).
% uet-thesis.cls: English graduation thesis, University of Engineering and Technology, VNU Hanoi.
% Mirror of the Typst template for review on Overleaf. Compile with XeLaTeX.
%
% Helpers with the names of the Typst template, for the chapter files:
%   \begin{formula} \begin{equation}...\label{eq:x}\end{equation}
%     \begin{symbols} \sym{$A$}{meaning} ... \end{symbols} \end{formula}
%   \begin{symbols}[11pt] ... \end{symbols}      legend, one line per symbol
%   \tnote{...}                                  note under a table, inside its float
%   \begin{algorithm}{caption}{label} ... \end{algorithm}   pseudo-code, numbered as a figure
%   \tablefont[11]                               table text size (12 pt by default)
\NeedsTeXFormat{LaTeX2e}
\ProvidesClass{uet-thesis}[2026/11/29 UET graduation thesis, Overleaf mirror]

\DeclareOption*{\PassOptionsToClass{\CurrentOption}{report}}
\ProcessOptions\relax
\LoadClass[a4paper,oneside]{report}

% ---------------------------------------------------------------- packages
\RequirePackage{iftex}
\RequireXeTeX
% Margins: top 2.5 cm, bottom 3 cm, left 3 cm, right 2 cm.
\RequirePackage[a4paper,top=2.5cm,bottom=3cm,left=3cm,right=2cm,footskip=1.3cm]{geometry}
\RequirePackage{amsmath}
\RequirePackage{fontspec}
\RequirePackage{unicode-math}
\RequirePackage{newunicodechar}
\RequirePackage{indentfirst}
\RequirePackage{titlesec}
\RequirePackage{titletoc}
\RequirePackage{caption}
\RequirePackage{graphicx}
\RequirePackage{array}
\RequirePackage{tabularx}
\RequirePackage{booktabs}
\RequirePackage{fancyvrb}
\RequirePackage{etoolbox}
\RequirePackage{xcolor}
\RequirePackage{url}
\RequirePackage[hidelinks,pdfpagelabels=true,bookmarksnumbered=true]{hyperref}
\RequirePackage[capitalise,noabbrev,nameinlink]{cleveref}

% ---------------------------------------------------------------- fonts
% Body: Times New Roman when the system has it, else TeX Gyre Termes (the same design).
% Mathematics: Latin Modern Math, the Computer Modern design the Typst side uses.
\IfFontExistsTF{Times New Roman}
  {\setmainfont{Times New Roman}}
  {\setmainfont{texgyretermes}[Extension=.otf, UprightFont=*-regular, BoldFont=*-bold,
     ItalicFont=*-italic, BoldItalicFont=*-bolditalic]}
\setmathfont{Latin Modern Math}
% Scaled to the width of Consolas, the code font of the Typst side.
\setmonofont{DejaVuSansMono}[Extension=.ttf, BoldFont=*-Bold, ItalicFont=*-Oblique,
  BoldItalicFont=*-BoldOblique, Scale=0.914]
% The arrow is drawn from the maths font, so it shows whatever the body font is.
\newunicodechar{→}{\ensuremath{\rightarrow}}

% 13 pt body; 1.3 lines is about 19.4 pt baseline to baseline; 6 pt between paragraphs.
\renewcommand\normalsize{%
  \@setfontsize\normalsize{13bp}{19.4bp}%
  \abovedisplayskip 10\p@ \@plus3\p@ \@minus4\p@
  \abovedisplayshortskip 6\p@ \@plus3\p@
  \belowdisplayshortskip 6\p@ \@plus3\p@ \@minus3\p@
  \belowdisplayskip \abovedisplayskip}
\normalsize
\setlength\parindent{1cm}
\setlength\parskip{6bp}
\frenchspacing
\setlength\emergencystretch{1em}
\raggedbottom
\newcommand\codefont{\fontsize{10.5bp}{14bp}\selectfont\ttfamily}
\newcommand\code[1]{{\codefont #1}}

% ---------------------------------------------------------------- headings
\renewcommand\chaptername{Chapter}
\renewcommand\bibname{References}
\renewcommand\contentsname{Table of contents}
\renewcommand\listfigurename{List of figures}
\renewcommand\listtablename{List of tables}

% A chapter opens a new page: "Chapter N" at 16 pt, then the title in upper case at 18 pt.
\titleformat{\chapter}[display]
  {\bfseries\raggedright}
  {\fontsize{16bp}{19bp}\selectfont\@chapapp\ \thechapter}
  {0.5cm}
  {\fontsize{18bp}{22bp}\selectfont\MakeUppercase}
% Front-matter headings and References: centred, 16 pt, upper case.
\titleformat{name=\chapter,numberless}[block]
  {\bfseries\centering\fontsize{16bp}{19bp}\selectfont}
  {}
  {0pt}
  {\MakeUppercase}
\titlespacing*{\chapter}{0pt}{1cm}{1cm}
\titlespacing*{name=\chapter,numberless}{0pt}{0pt}{1cm}
% Numbering "1.1." and "1.1.1.", with the trailing full stop.
\titleformat{\section}{\bfseries\raggedright\fontsize{14bp}{17bp}\selectfont}{\thesection.}{0.5em}{}
\titlespacing*{\section}{0pt}{1.4em}{0.9em}
\titleformat{\subsection}{\bfseries\raggedright\fontsize{13bp}{16bp}\selectfont}{\thesubsection.}{0.5em}{}
\titlespacing*{\subsection}{0pt}{1.2em}{0.8em}
\titleformat{\subsubsection}{\bfseries\itshape\raggedright\fontsize{13bp}{16bp}\selectfont}{\thesubsubsection.}{0.5em}{}
\titlespacing*{\subsubsection}{0pt}{1.2em}{0.8em}
\setcounter{secnumdepth}{3}
\setcounter{tocdepth}{2}% chapter, section, subsection: three levels

% Unnumbered chapter-level heading for the front matter; with [toc] it is listed in the contents.
\newcommand\frontheading[2][]{%
  \chapter*{#2}%
  \ifx\relax#1\relax\else\addcontentsline{toc}{chapter}{#2}\fi}

% ---------------------------------------------------------------- contents and lists
\newcommand\uet@dots{\titlerule*[0.5em]{.}}
\newcommand\uet@tocpage{\nobreak\uet@dots\nobreak\hb@xt@\@pnumwidth{\hss\thecontentspage}%
  \hspace*{-\@pnumwidth}}
\titlecontents{chapter}[1.5em]
  {\addvspace{3pt}\bfseries}
  {\contentslabel[\thecontentslabel.]{1.5em}}
  {\hspace*{-1.5em}}
  {\uet@tocpage}
\titlecontents{section}[3.6em]
  {}
  {\contentslabel[\thecontentslabel.]{2.1em}}
  {}
  {\uet@tocpage}
\titlecontents{subsection}[6.4em]
  {}
  {\contentslabel[\thecontentslabel.]{2.8em}}
  {}
  {\uet@tocpage}
\titlecontents{figure}[5.6em]
  {}
  {\contentslabel[\figurename~\thecontentslabel]{5.6em}}
  {}
  {\uet@tocpage}
\titlecontents{table}[5.6em]
  {}
  {\contentslabel[\tablename~\thecontentslabel]{5.6em}}
  {}
  {\uet@tocpage}
\newcommand\uet@startlist[1]{\begingroup\setlength\parskip{0pt}\@starttoc{#1}\endgroup}
% The lists are listed in the contents; the contents title is not.
\renewcommand\tableofcontents{\chapter*{\contentsname}\uet@startlist{toc}}
\renewcommand\listoffigures{\frontheading[toc]{\listfigurename}\uet@startlist{lof}}
\renewcommand\listoftables{\frontheading[toc]{\listtablename}\uet@startlist{lot}}

% ---------------------------------------------------------------- floats and captions
% About one blank line of white space between running text and a figure, table or equation.
\newlength\figuregap
\setlength\figuregap{26bp}
\setlength\intextsep{\figuregap}
\setlength\textfloatsep{\figuregap}
\setlength\floatsep{\figuregap}
\g@addto@macro\@floatboxreset\centering
\renewcommand\topfraction{0.9}
\renewcommand\bottomfraction{0.8}
\renewcommand\textfraction{0.07}
\renewcommand\floatpagefraction{0.8}
\def\fps@figure{!htbp}\def\fps@table{!htbp}
% Captions: "Figure 2.1. Caption" with a bold label; above tables, below figures.
\captionsetup{font=normalsize, labelfont=bf, labelsep=period, justification=centering, skip=12bp}
\captionsetup[figure]{position=bottom}
\captionsetup[table]{position=top}
\crefname{chapter}{Chapter}{Chapters}
\crefname{section}{Section}{Sections}
\crefname{subsection}{Section}{Sections}
\crefname{subsubsection}{Section}{Sections}
\crefname{figure}{Figure}{Figures}
\crefname{table}{Table}{Tables}
\crefname{equation}{Equation}{Equations}
\creflabelformat{equation}{#2(#1)#3}

% Tables: 12 pt by default, booktabs rules, 6 pt cell padding. \tablefont[11] for a smaller table.
\newcommand\tablefont[1][12]{\fontsize{#1bp}{\dimexpr#1bp*6/5\relax}\selectfont}
\AtBeginEnvironment{table}{\tablefont\setlength\tabcolsep{6bp}\renewcommand\arraystretch{1.15}}
% Column types for tabularx. L{f}, R{f}, C{f}: left, right, centred columns taking f shares of the
% free width (the factors of one table add up to its number of such columns). Typst's "1fr" is L{1}.
\newcolumntype{L}[1]{>{\hsize=#1\hsize\linewidth=\hsize\raggedright\arraybackslash}X}
\newcolumntype{R}[1]{>{\hsize=#1\hsize\linewidth=\hsize\raggedleft\arraybackslash}X}
\newcolumntype{C}[1]{>{\hsize=#1\hsize\linewidth=\hsize\centering\arraybackslash}X}

% Note under a table: the setting and footnotes that do not fit the one-line caption.
\newcommand\tnote[1]{\par\vspace{0.35em}%
  {\fontsize{11bp}{14bp}\selectfont\setlength\parindent{0pt}\justifying\noindent\emph{Note.} #1\par}}
\providecommand\justifying{\leftskip0pt\rightskip0pt\parfillskip0pt plus1fil\relax}

% Cheat-sheet legend after an equation or pseudo-code listing: symbol, dash, meaning, one per line.
\newcommand\sym[2]{#1 & – & #2 \\}
\newenvironment{symbols}[1][12pt]
  {\par\vspace{0.5em}\begingroup\fontsize{#1}{\dimexpr#1*13/10\relax}\selectfont
   \setlength\parindent{0pt}\raggedright\setlength\tabcolsep{0.25em}%
   \renewcommand\arraystretch{1.1}%
   \hspace*{1cm}\tabularx{\dimexpr\linewidth-1cm\relax}{@{}l c X@{}}}
  {\endtabularx\par\endgroup\vspace{0.5em}}

% A displayed equation with its legend, kept on one page and padded like a figure.
% The display starts its own paragraph, whose empty first line is taken back from the gap above
% (all of it discarded at the top of a page). No page break is allowed between the equation and
% its legend.
\newenvironment{formula}
  {\par\addvspace{\figuregap}\vspace{-\baselineskip}\vspace{-\parskip}%
   \abovedisplayskip\z@ \abovedisplayshortskip\z@ \belowdisplayskip\z@ \belowdisplayshortskip\z@
   \predisplaypenalty\@M \postdisplaypenalty\@M}
  {\par\addvspace{\figuregap}}

% Pseudo-code, numbered and listed as a figure: a rule above and below, caption below.
\newenvironment{algorithm}[2]
  {\def\uet@algcaption{#1}\def\uet@alglabel{#2}%
   \begin{figure}[!htbp]\raggedright\setlength\parindent{0pt}\fontsize{11bp}{15bp}\selectfont
   \hrule height0.8pt\kern6pt}
  {\par\kern6pt\hrule height0.8pt
   \centering\normalsize\caption{\uet@algcaption}\label{\uet@alglabel}\end{figure}}
\fvset{fontsize=\fontsize{10.5bp}{14bp}\selectfont}

\renewenvironment{quote}
  {\list{}{\leftmargin=1cm\rightmargin=1cm\topsep=6pt}\item\relax}
  {\endlist}

% References: listed in the contents.
\patchcmd{\thebibliography}{\chapter*{\bibname}}{\chapter*{\bibname}\addcontentsline{toc}{chapter}{\bibname}}{}{}
% IEEEtran.bst control entry (from IEEEtran.cls): no "[Online]" tag, "et al." from seven names.
\def\bstctlcite{\@ifnextchar[{\uet@bstctlcite}{\uet@bstctlcite[@auxout]}}
\def\uet@bstctlcite[#1]#2{\@bsphack\@for\@citeb:=#2\do{%
  \edef\@citeb{\expandafter\@firstofone\@citeb}%
  \if@filesw\immediate\write\csname #1\endcsname{\string\citation{\@citeb}}\fi}\@esphack}

\pagestyle{plain}

% ---------------------------------------------------------------- front-matter fields
\newcommand\thesistitle[1]{\def\uet@title{#1}}
\newcommand\thesisauthor[1]{\def\uet@author{#1}}
\newcommand\supervisor[1]{\def\uet@supervisor{#1}}
\newcommand\major[1]{\def\uet@major{#1}}
\newcommand\placeyear[1]{\def\uet@placeyear{#1}}
\newcommand\logo[1]{\def\uet@logo{#1}}
\newcommand\keywords[1]{\def\uet@keywords{#1}}
\newcommand\acknowledgementfile[1]{\def\uet@ackfile{#1}}
\newcommand\abstractfile[1]{\def\uet@abstractfile{#1}}
\def\uet@title{[TO FILL: thesis title]}
\def\uet@author{[TO FILL: author]}
\def\uet@supervisor{[TO FILL: supervisor]}
\def\uet@major{[TO FILL: major]}
\def\uet@placeyear{Ha Noi - 20\_\_}
\def\uet@keywords{[TO FILL: at most four keyword phrases]}

% Abbreviations, printed as a table sorted case-insensitively.
\ExplSyntaxOn
\seq_new:N \g_uet_abbrev_seq
\tl_new:N \g_uet_abbrev_rows_tl
\NewDocumentCommand \abbreviation { m m }
  { \seq_gput_right:Nn \g_uet_abbrev_seq { {#1} {#2} } }
\cs_new:Npn \__uet_abbrev_key:nn #1 #2 { \str_foldcase:n {#1} }
\cs_new:Npn \__uet_abbrev_row:nn #1 #2 { \tl_gput_right:Nn \g_uet_abbrev_rows_tl { \textbf{#1} & #2 \\ } }
\NewDocumentCommand \uet@printabbreviations { }
  {
    \seq_gsort:Nn \g_uet_abbrev_seq
      {
        \str_compare:eNeTF { \__uet_abbrev_key:nn ##1 } > { \__uet_abbrev_key:nn ##2 }
          { \sort_return_swapped: } { \sort_return_same: }
      }
    \tl_gclear:N \g_uet_abbrev_rows_tl
    \seq_map_inline:Nn \g_uet_abbrev_seq { \__uet_abbrev_row:nn ##1 }
    \begingroup \setlength\parindent{0pt} \tablefont \renewcommand\arraystretch{1.15}
    \noindent
    \begin{tabularx}{\linewidth}{@{}p{3cm} L{1}@{}}
      \toprule \textbf{Abbreviation} & \textbf{Meaning} \\ \midrule
      \tl_use:N \g_uet_abbrev_rows_tl
      \bottomrule
    \end{tabularx}
    \endgroup
  }
\NewDocumentCommand \uet@hasabbreviations { } { \seq_if_empty:NF \g_uet_abbrev_seq }
\ExplSyntaxOff

% ---------------------------------------------------------------- fixed pages
% Cover and title page fill the text block. On the cover a double frame (2.5 pt and 0.8 pt rules,
% 3 pt apart) runs along the margins, and the text keeps 0.8 cm from it.
\newlength\uet@framepad
\newcommand\uet@rect[3]{% #1 width, #2 height, #3 rule: an empty rectangle, bottom on the baseline
  \vbox to #2{\hrule height #3\relax
    \hbox to #1{\vrule width #3 height \dimexpr#2-2\dimexpr#3\relax\relax\hfil\vrule width #3}%
    \hrule height #3\relax}}
\newcommand\uet@coverline[3]{{\fontsize{#1}{#2}\selectfont #3\par}}
\newcommand\uet@coverbody[1]{% #1: 1 for the title page (supervisor line)
  \parindent0pt\parskip0pt\centering\bfseries
  \uet@coverline{12bp}{15bp}{VIETNAM NATIONAL UNIVERSITY, HANOI\\
    UNIVERSITY OF ENGINEERING AND TECHNOLOGY}%
  \ifdefined\uet@logo\vspace{0.8cm}\includegraphics[width=2.6cm]{\uet@logo}\par\fi
  \vspace{0pt plus1fill}
  \uet@coverline{14bp}{17bp}{\uet@author}%
  \vspace{0pt plus1fill}
  \uet@coverline{18bp}{23bp}{\MakeUppercase{\uet@title}}%
  \vspace{0pt plus1fill}
  \uet@coverline{14bp}{17bp}{Major: \uet@major}%
  \ifnum#1=1
    \vspace{0pt plus1fill}
    {\raggedright\leftskip1.5cm\uet@coverline{14bp}{17bp}{Supervisor: \uet@supervisor}}%
  \fi
  \vspace{0pt plus2fill}
  \uet@coverline{12bp}{15bp}{\MakeUppercase{\uet@placeyear}}}
\newcommand\uet@coverpage[2]{% #1: framed (1/0), #2: title page (1/0)
  \clearpage\thispagestyle{empty}%
  \begingroup
  \ifnum#1=1 \setlength\uet@framepad{\dimexpr3pt+0.8cm\relax}\else\setlength\uet@framepad{0pt}\fi
  \noindent
  \ifnum#1=1
    \rlap{\uet@rect{\textwidth}{\textheight}{2.5pt}}%
    \rlap{\hskip3pt\raise3pt\uet@rect{\dimexpr\textwidth-6pt}{\dimexpr\textheight-6pt}{0.8pt}}%
  \fi
  \hskip\uet@framepad
  \raise\uet@framepad\vbox to \dimexpr\textheight-2\uet@framepad\relax{%
    \hsize=\dimexpr\textwidth-2\uet@framepad\relax\linewidth=\hsize
    \uet@coverbody{#2}}%
  \par
  \endgroup
  \clearpage}

% Front matter is numbered i, ii, ... from the cover; the cover and title page show no number.
\newcommand\makefrontmatter{%
  \pagenumbering{gobble}%
  \uet@coverpage{1}{0}%
  \uet@coverpage{0}{1}%
  \pagenumbering{roman}\setcounter{page}{3}%
  % A personal, signed oath in the form of UET's "Lời cam đoan". No supervisor's approval page:
  % UET's regulation for standard and high-quality programmes does not require one.
  \frontheading{Authorship}
  I declare that this graduation thesis, entitled “\uet@title”, is my own work, carried out under the supervision of \uet@supervisor. Everything written in it is honest and accurate. It copies nothing from other documents and uses no result of another person without citing it. The software and experiments were built by me for this project, and the code, models and data of others that they rely on are credited. If any of these commitments is broken, I accept full responsibility under the regulations of the University of Engineering and Technology, Vietnam National University, Hanoi.\par
  \vspace{1.5cm}
  {\raggedleft\begin{minipage}{8cm}\centering
    Ha Noi, \makebox[4.5cm]{\xleaders\hbox{.}\hfill}\par\vspace{0.4cm}
    Student\par\vspace{2.6cm}
    \uet@author
  \end{minipage}\par}
  \frontheading{Acknowledgement}
  \input{\uet@ackfile}
  \frontheading{Abstract}
  \begingroup
    % Abstract: 12 pt at the same 1.3 line spacing.
    \renewcommand\normalsize{\@setfontsize\normalsize{12bp}{17.9bp}}\normalsize
    \input{\uet@abstractfile}\par
    \textbf{\textit{Keywords: }}\uet@keywords\par
  \endgroup
  \tableofcontents
  \listoffigures
  \listoftables
  \uet@hasabbreviations{\frontheading[toc]{Abbreviations}\uet@printabbreviations}%
  \clearpage
  \pagenumbering{arabic}}

\endinput
