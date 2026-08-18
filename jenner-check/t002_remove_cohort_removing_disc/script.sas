/* Adapted from "SAS Macros/remove_cohort_removing_disc.sas" (eashton/transfer_auto_appeal).
   Original macro joins spr_int.raw_biog_prog_union (self-joined for discharge/transfer
   pairing) and spr_int.raw_nondiploma_granting_school -- both SQL Server OLEDB
   libraries that only exist on the NYC DOE network. Substitution: both are
   recreated here as small mock datasets with the columns the macro reads
   (id, dbn, disc_date, disc_code, disc_document_code, admission_date, univ_flag),
   using the same discharge-code literals ('08','15','10','11','26'...'62') and
   DOE incarceration/HSE-program DBNs the macro's own comments name, so the
   cohort-removal business logic runs unmodified against synthetic students.
   DBNs used ('79X695' etc.) are public NYC DOE program identifiers, not
   individual-level data. */

libname spr_int (work);
libname hst (work);

%let current_year = 2022;

data hst.stu_v02;
	length id $9 grad_dbn $6 alt_cohort_dbn $6 grad_discharge $2;
	input id $ grad_dbn $ alt_cohort_dbn $ grad_discharge $ grad_cohort_member alt_cohort_member;
	datalines;
100000001 84K101 .      .  1 .
100000002 84K101 .      .  1 .
100000003 .      84K395 .  . 1
100000004 .      84K417 .  . 1
100000005 84K420 .      .  1 .
;
run;

/* source system stores admission/discharge timestamps as SQL Server datetimes,
   which the macro converts with datepart() -- mirrored here with real datetime
   values so datepart(t2.disc_date) behaves the same as it does against the
   live NYC DOE source */
data spr_int.raw_biog_prog_union;
	length id $9 dbn $6 disc_code $2 disc_document_code $1;
	input id $ dbn $ admission_date : datetime20. disc_date : datetime20. disc_code $ disc_document_code $;
	format admission_date disc_date datetime20.;
	datalines;
100000001 84K101 01SEP2019:00:00:00 15JUN2022:00:00:00 26 .
100000002 84K101 01SEP2019:00:00:00 03NOV2021:00:00:00 08 .
100000003 84K395 01SEP2020:00:00:00 10MAR2022:00:00:00 11 X
100000004 84K417 01SEP2020:00:00:00 20MAY2022:00:00:00 11 Y
100000005 84K420 01SEP2019:00:00:00 01APR2022:00:00:00 15 .
;
run;

data spr_int.raw_nondiploma_granting_school;
	length dbn $6 univ_flag $4;
	input dbn $ univ_flag $;
	datalines;
84K395 .
84K417 NDPL
;
run;

%remove_cohort_removing_disc (dsn_in = hst.stu_v02, dsn_out = hst.stu_v03);

proc print data = hst.stu_v03 noobs;
	title "Mock students after cohort-removing discharge evaluation";
	var id grad_dbn alt_cohort_dbn grad_cohort_member alt_cohort_member cohort_removing;
run;
