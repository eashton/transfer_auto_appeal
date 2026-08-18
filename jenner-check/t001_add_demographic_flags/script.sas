/* Adapted from "SAS Macros/add_demographic_flags.sas" (eashton/transfer_auto_appeal).
   Original macro joins two SQL Server OLEDB libraries (hst.demimmutableforstu,
   hst.demmutableforstu) that only exist on the NYC DOE network, keyed by
   individual student id across three school years. Substitution: both source
   tables are recreated here as small mock datasets with synthetic ids and the
   same columns the macro reads (ethnic_code/ethnic_desc, iep, ell, meal_code,
   former_swd, swd, former_lep, lep_eligibility, poverty), so the macro's own
   subgroup-flag business logic runs unmodified against synthetic students. */

libname hst (work);

%let current_year = 2022;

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
