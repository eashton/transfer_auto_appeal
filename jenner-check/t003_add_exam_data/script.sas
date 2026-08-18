/* Adapted from "SAS Macros/add_exam_data.sas" (eashton/transfer_auto_appeal).
   Original macro joins spr_int.raw_regent_rct, spr_int.lookup_regent_coursecd,
   and spr_int.raw_state_exam_nysaa -- SQL Server OLEDB libraries that only
   exist on the NYC DOE network. Substitution: all three are recreated here
   as small mock datasets with the same columns/course codes the macro reads
   (Regents exam course codes like 'engl'/'geom'/'glob'/'livn', NYSAA alternate
   assessment subjects), so the macro's own level-cutoff scoring logic (the
   55/65/79/80/85 score thresholds per subject) runs unmodified against
   synthetic exam records. The macro definition itself is unchanged; it is
   inlined here (rather than split into autoexec.sas, as the upstream
   sasautos-based driver does) only so this file is runnable standalone. */

libname spr_int (work);
libname hst (work);

%macro add_exam_data (dsn_out = , dsn_in = );

proc sql;
create table all_exams as

select t1.id, t2.mark, t3.exam
from &dsn_in as t1
	inner join spr_int.raw_regent_rct as t2
	on t1.id = t2.id
	inner join  spr_int.lookup_regent_coursecd as t3
	on t2.coursecd = t3.coursecd and t3.exam_type = 'REGENT'

union all

select t1.id, put(t2.level, 1.) as mark, t2.subject as exam
from &dsn_in as t1
	inner join spr_int.raw_state_exam_nysaa as t2
	on t1.id = t2.id
where exam_grade_level = '11';
quit;

data all_exam_levels;
set all_exams;
score = input(mark, best.);
if score = . then delete;
if exam in ('ELA','MTH','SCI','SOC') then do; /*these are NYSAA codes*/
	priority = 2; /* Regents (priority 1) prioritized over NSAA (priority 2) */
	level = score;
	subject = exam;
	end;
else priority = 1;
if exam in ('esci','phys','livn','chem') then do;
	subject = 'SCI';
	level = 1; if score >= 55 then level = 2; if score >= 65 then level = 3; if score >= 85 then level = 4;
	end;
if exam in ('hist','glob') then do;
	subject = 'SOC';
	level = 1; if score >= 55 then level = 2; if score >= 65 then level = 3; if score >= 85 then level = 4;
	end;
if exam in ('engl') then do;
	subject = 'ELA';
	level = 1; if score >= 65 then level = 2; if score >= 79 then level = 3; if score >= 85 then level = 4;
	end;
if exam in ('inta', 'geom','algt') then do;
	subject = 'MTH';
	level = 1; if score >= 65 then level = 2; if score >= 80 then level = 3; if score >= 85 then level = 4;
	if exam = 'algt' and score in ('79','80') then level = 3;
	end;
run;

proc sort data = all_exam_levels;
by id subject priority descending level;
run;

proc sort data = all_exam_levels out = best_exam_level_tall nodupkey;
by id subject;
run;

proc transpose data = best_exam_level_tall out = best_exam_level_wide;
var level;
id subject;
by id;
run;

proc sql;
create table &dsn_out as
select t1.*, t2.ELA, t2.MTH, t2.SCI, t2.SOC
from &dsn_in as t1
	left join best_exam_level_wide as t2
	on t1.id = t2.id;
quit;

%mend;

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
