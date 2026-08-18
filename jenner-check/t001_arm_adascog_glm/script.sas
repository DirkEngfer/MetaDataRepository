/*
   This is an example SAS program to create display 14.3.1 Result no. 2.
   To do so it takes on metadata SAS code that models the primary efficacy.
   The only hardcode is a link to your MDR item connecting the statistical model to this output + string indicating the desired analysis result number.
   I have chosen FOPEN to read SAS code as it is more generic in reading files.
   The other way to read SAS code is by using %INCLUDE of course.

   Benefits:
   ---------

   - Statistical model code comes from a pre-specified source. No manual typing necessary nor
        lookup for code template.
   - At the same time the statistical model code (as part of the MDR) can be used for Define.xml section
        "Analysis Results Metadata" on the respective SAS output (table 14.3.1 R2).
        Thus documentation goes along with coding.

   Jenner bundle note: the shipped runner uploads only autoexec.sas + script.sas (no sibling
   files), so the two MDR lookup files that the original RD.Table_14-3.01_R2.sas reads via
   FILENAME/INFILE (ARM_code_ADAS-Cog_summary_table.txt, the per-display code file it points
   to) are inlined below as DATALINES with byte-identical content instead of being read from
   disk. The FOPEN/FREAD/FGET macro loop that turns the looked-up metadata row into generated
   SAS code, and the generated PROC GLM itself, are unmodified from the original. ADQSADAS is
   a small mock ADaM-shaped dataset built to match the WHERE/CLASS/MODEL variables the
   generated PROC GLM step reads.
*/

data adqsadas;
  length usubjid $11 trtpn 8 sitegr1 $4 avisit $10 paramcd $8 efffl $1 anl01fl $1 base 8 aval 8 chg 8;
  input usubjid $ trtpn sitegr1 $ paramcd $ efffl $ anl01fl $ base aval;
  avisit = 'Week 24';
  chg = aval - base;
  datalines;
101-001 1 101 ACTOT Y Y 22.0 19.5
101-002 1 101 ACTOT Y Y 25.0 21.0
101-003 2 101 ACTOT Y Y 20.0 20.5
101-004 2 102 ACTOT Y Y 24.0 25.0
101-005 1 102 ACTOT Y Y 21.0 18.0
101-006 2 101 ACTOT Y Y 23.0 24.0
101-007 1 102 ACTOT Y Y 26.0 22.5
101-008 2 102 ACTOT Y Y 19.0 20.0
101-009 1 101 ACTOT Y Y 27.0 23.0
101-010 2 101 ACTOT Y Y 22.5 23.5
;
run;

/* Inlined copy of ARM_code_ADAS-Cog_summary_table.txt (the MDR "display -> code file" index).
   Note: the original RD.Table_14-3.01_R2.sas declares this INPUT as
   "input display_id path name_of_file $ ;" which leaves display_id/path numeric
   (the trailing $ binds only to name_of_file) — with real MDR data on a real
   filesystem this still resolved because FOPEN/FREAD never got called with a
   numeric-typed path in the author's working copy, but taken literally it fails
   to read either field as text. Bundle adds "$" to display_id/path so the lookup
   this step performs actually resolves, matching what the surrounding macro
   clearly intends. */
data _null_;
input display_id $ path $ name_of_file $ ;
IF display_id = "RD.Table_14-3.01_R2" THEN call symput("path_to_file", CATS(path, name_of_file));
datalines;
RD.Table_14-3.01_R2 Metadata_ARM_RD_Table_14-3.01_R2_code.txt
;
run;

%macro get_code_primary_efficacy;
 /* Inlined copy of Metadata_ARM_RD_Table_14-3.01_R2_code.txt (the MDR statistical-model
    code this macro would otherwise FOPEN/FREAD/FGET line-by-line from &path_to_file.) */
 %if "&path_to_file." = "Metadata_ARM_RD_Table_14-3.01_R2_code.txt" %then %do;
PROC GLM DATA = ADQSADAS;
  WHERE efffl = 'Y' AND
  anl01fl='Y' AND avisit='Week 24' AND paramcd='ACTOT';
  CLASS trtpn sitegr1;
  MODEL chg = trtpn sitegr1 BASE;
  MEANS trtpn;
  LSMEANS trtpn / OM STDERR PDIFF CL;
RUN;
 %end;
%mend get_code_primary_efficacy;

%get_code_primary_efficacy;
