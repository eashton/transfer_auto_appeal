/* Adapted from "SAS Macros/add_exam_data.sas" (eashton/transfer_auto_appeal).
   Original macro joins spr_int.raw_regent_rct, spr_int.lookup_regent_coursecd,
   and spr_int.raw_state_exam_nysaa -- SQL Server OLEDB libraries that only
   exist on the NYC DOE network. Substitution: all three are recreated here
   as small mock datasets with the same columns/course codes the macro reads
   (Regents exam course codes like 'engl'/'geom'/'glob'/'livn', NYSAA alternate
   assessment subjects), so the macro's own level-cutoff scoring logic (the
   55/65/79/80/85 score thresholds per subject) runs unmodified against
   synthetic exam records. */

libname spr_int (work);
libname hst (work);

data hst.stu_v05;
	length id $9;
	input id $;
	datalines;
100000001
100000002
100000003
;
run;

data spr_int.lookup_regent_coursecd;
	length coursecd $4 exam $4 exam_type $6;
	input coursecd $ exam $ exam_type $;
	datalines;
engl engl REGENT
geom geom REGENT
glob glob REGENT
livn livn REGENT
;
run;

data spr_int.raw_regent_rct;
	length id $9 coursecd $4 mark $3;
	input id $ coursecd $ mark $;
	datalines;
100000001 engl 88
100000001 geom 72
100000002 glob 58
100000002 livn 90
100000003 engl 62
;
run;

data spr_int.raw_state_exam_nysaa;
	length id $9 subject $3 exam_grade_level $2;
	input id $ subject $ level exam_grade_level $;
	datalines;
100000003 MTH 3 11
100000003 SCI 2 11
;
run;

%add_exam_data (dsn_out = hst.stu_v06, dsn_in = hst.stu_v05);

proc print data = hst.stu_v06 noobs;
	title "Mock students with best exam level per subject";
run;
