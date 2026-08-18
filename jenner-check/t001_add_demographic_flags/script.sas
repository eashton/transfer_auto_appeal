/* Adapted from "SAS Macros/add_demographic_flags.sas" (eashton/transfer_auto_appeal).
   Original macro joins two SQL Server OLEDB libraries (hst.demimmutableforstu,
   hst.demmutableforstu) that only exist on the NYC DOE network, keyed by
   individual student id across three school years. Substitution: both source
   tables are recreated here as small mock datasets with synthetic ids and the
   same columns the macro reads (ethnic_code/ethnic_desc, iep, ell, meal_code,
   former_swd, swd, former_lep, lep_eligibility, poverty), so the macro's own
   subgroup-flag business logic runs unmodified against synthetic students.
   The macro definition itself is unchanged; it is inlined here (rather than
   split into autoexec.sas, as the upstream sasautos-based driver does) only
   so this file is runnable standalone. */

libname hst (work);

%let current_year = 2022;

%macro add_demographic_flags (dsn_out = , dsn_in = );

proc sql;
create table stu_with_doe_dem as
select t1.*, im.ethnic_code, 	y1.iep as y1_iep,
								y2.iep as y2_iep,
								y3.iep as y3_iep,
								y1.ell as y1_ell,
								y2.ell as y2_ell,
								y3.ell as y3_ell,
								y3.meal_code
from &dsn_in as t1
	left join hst.demimmutableforstu as im
	on t1.id = im.id
	left join hst.demmutableforstu as y3
	on t1.id = y3.id and y3.year = &current_year
	left join hst.demmutableforstu as y2
	on t1.id = y2.id and y2.year = %eval (&current_year - 1)
	left join hst.demmutableforstu as y1
	on t1.id = y1.id and y1.year = %eval (&current_year - 2);
quit;

data &dsn_out;
set stu_with_doe_dem;
drop student_id local_id distrct_beds district_name;
length group_ethnic $40 group_lep $30 group_swd $30 group_econ $30  ;
if ethnic_code in ('C','D','2') then group_ethnic = 'Asian or Pacific Islander';
if ethnic_code in ('A','3') then group_ethnic = 'Hispanic or Latino';
if ethnic_code in ('4','E') then group_ethnic = 'Black or African American';
if ethnic_code in ('5','F') then group_ethnic = 'White';
if ethnic_code in ('1','B') then group_ethnic = 'American Indian or Alaska Native';
if ethnic_code in ('G','6',' ') then group_ethnic = 'Multiracial';
if ethnic_desc ^= ' ' then group_ethnic = ethnic_desc;  /*SED ethnic data overwrites DOE data*/
if former_swd = 'YES' or y1_iep = 1 or y2_iep = 1 then group_swd = 'Former SWD';
if swd ^= ' ' or y3_iep = 1 then group_swd = 'Students with Disabilities'; /*current SWD overwrites former */
if former_lep = 'YES' or y1_ell = 1 or y2_ell = 1 then group_lep = 'Former LEP';
if lep_eligibility = 'YES' or y3_ell = 1 then group_lep = 'Limited English Proficient'; /*current LEP overwrites former */
if poverty = 'YES' or meal_code in ('A','1','2') then group_econ = 'Economic Disadvantage';
run;

%mend;

data hst.stu_roster;
	length id $9 local_id $9 distrct_beds $6 district_name $30 school_name $30
	       former_swd $3 swd $3 former_lep $3 lep_eligibility $3 poverty $3;
	input id $ local_id $ school_name & $30. former_swd $ swd $
	      former_lep $ lep_eligibility $ poverty $;
	distrct_beds = '310100';
	district_name = 'Mock Community School District';
	datalines;
100000001 L001 Riverview Community HS NO  NO  NO  NO  YES
100000002 L002 Riverview Community HS YES NO  NO  NO  NO
100000003 L003 Harborside Transfer Academy NO  YES NO  NO  YES
100000004 L004 Harborside Transfer Academy NO  NO  YES NO  NO
100000005 L005 Riverview Community HS NO  NO  NO  YES YES
;
run;

data hst.demimmutableforstu;
	length id $9 ethnic_code $1 ethnic_desc $30;
	input id $ ethnic_code $ ethnic_desc & $30.;
	datalines;
100000001 A .
100000002 4 .
100000003 5 .
100000004 C .
100000005 G .
;
run;

data hst.demmutableforstu;
	length id $9 meal_code $1;
	input id $ year iep ell meal_code $;
	datalines;
100000001 2022 0 0 1
100000001 2021 0 0 1
100000001 2020 0 0 2
100000002 2022 1 0 A
100000002 2021 1 0 A
100000002 2020 0 0 A
100000003 2022 0 1 2
100000003 2021 0 1 2
100000003 2020 0 0 2
100000004 2022 1 0 1
100000004 2021 0 0 1
100000004 2020 0 0 1
100000005 2022 0 0 A
100000005 2021 0 0 A
100000005 2020 0 0 A
;
run;

%add_demographic_flags (dsn_out = hst.stu_with_flags, dsn_in = hst.stu_roster);

proc print data = hst.stu_with_flags noobs;
	title "Mock students with demographic subgroup flags";
	var id group_ethnic group_swd group_lep group_econ;
run;
