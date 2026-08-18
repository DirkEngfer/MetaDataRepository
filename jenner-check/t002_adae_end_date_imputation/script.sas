/*
  Use metadata for imputation of partial end date, as selected from your repository

  see template for imputation code: https://www.lexjansen.com/phuse/2006/po/PO11.pdf
  page 5.

  Jenner bundle note: adapted from adae.sas. The shipped runner uploads only
  autoexec.sas+script.sas (no sibling files), so the metadata lookup file
  EndDayImputation.txt is inlined below as DATALINES with byte-identical content
  in place of the original FILENAME/INFILE read from /home/dirk/Dokumente/MDR/.
  "set ...;" in the original is a placeholder for the caller's real AE dataset;
  this bundle supplies a small mock AE dataset (partial SDTM end dates, format
  --MMMYYYY when the day is masked) so the generated imputation logic has
  something to impute against. The imputation rule's own logic (the "day
  missing, month present -> last day of that month" calculation) is unchanged;
  the macro variable holding it is built as a quoted string-literal
  concatenation rather than the original's %STR()-quoted form, which is
  equivalent once resolved.
*/

data ae;
  length usubjid $11 aeterm $20 endd_ $9;
  input usubjid $ aeterm $ endd_ $;
  enddt = .;
  datalines;
101-001 HEADACHE --JUL2021
101-002 NAUSEA 15JUL2021
101-003 DIZZINESS --FEB2020
101-004 RASH --SEP2021
;
run;

/* Inlined copy of EndDayImputation.txt (the MDR imputation-rule metadata) */
data _null_;
INFILE datalines dlm='|' dsd truncover;
INPUT study $ rulename :$50. applicable_var $ rule_short  :$50. description  :$50.;
IF applicable_var = "AEENDTC" THEN DO;
  IF rule_short = "Last_of_month" THEN
  DO;
    CALL SYMPUT('impute_by_last_of_month',
       'if enddt = . and endd_ ne "" then do;'
       || 'if substr(endd_,1,2) = "--" and substr(endd_,3,3) ne "---" then '
       || 'ienddt=intnx("month",input(trim("01")||substr(endd_,3),date9.),1)-1;'
       || 'end;');
  END;
END;
datalines;
abc|ImputeMissingEndDayS|AEENDTC|"Last_of_month"|"If the partial date is a stop date, a '28/29/30/31' was used for the day (dependent on the month and year)"
;
run;

data adae;
  set ae;
  &impute_by_last_of_month.;
  format ienddt date9.;
run;

proc print data=adae noobs;
  var usubjid aeterm endd_ ienddt;
run;
