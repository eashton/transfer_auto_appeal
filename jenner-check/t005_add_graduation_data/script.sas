/* Adapted from "SAS Macros/add_graduation_data.sas" (eashton/transfer_auto_appeal).
   Original macro joins spr_int.raw_biog_prog_union -- a SQL Server OLEDB
   library that only exists on the NYC DOE network -- to find each student's
   most recent graduation-coded discharge on or before a fixed date
   (&current_FDOS, "first day of school"). Substitution: the source table is
   recreated here as a small mock dataset with synthetic student ids and the
   same graduation discharge codes the macro's own WHERE clause names
   ('26','27','28','30','47','62'), so the macro's own most-recent-discharge
   dedup logic (PROC SORT NODUPKEY on descending disc_date) runs unmodified.
   The macro definition itself is unchanged; it is inlined here (rather than
   split into autoexec.sas, as the upstream sasautos-based driver does) only
   so this file is runnable standalone. */

libname spr_int (work);
libname hst (work);

%let current_FDOS = '08SEP2022'd;

%macro add_graduation_data 	(dsn_in = , dsn_out = );

proc sql;
create table all_graduation_discharges as
select t1.id, datepart(t2.disc_date) as disc_date format mmddyy10., t2.disc_code
from &dsn_in as t1
	inner join spr_int.raw_biog_prog_union as t2
	on t1.id = t2.id and t2.disc_code in ('26','27','28','30','47','62') and datepart(disc_date) <= &current_FDOS
order by id, disc_date desc;
quit;

proc sort data = all_graduation_discharges out = latest_grad_discharge nodupkey;
by id;
run;

proc sql;
create table &dsn_out as
select t1.*, t2.disc_code as grad_discharge
from &dsn_in as t1
	left join latest_grad_discharge as t2
	on t1.id = t2.id;
quit;

%mend;

data hst.stu_v01;
	length id $9;
	input id $;
	datalines;
100000001
100000002
100000003
;
run;

/* source system stores discharge timestamps as SQL Server datetimes, which
   the macro converts with datepart() -- mirrored here with real datetime
   values, same convention used in remove_cohort_removing_disc.sas */
data spr_int.raw_biog_prog_union;
	length id $9 disc_code $2;
	input id $ disc_date : datetime20. disc_code $;
	format disc_date datetime20.;
	datalines;
100000001 15JUN2021:00:00:00 26
100000001 20DEC2021:00:00:00 08
100000002 10AUG2022:00:00:00 30
100000002 01SEP2022:00:00:00 11
100000003 01JUL2020:00:00:00 15
;
run;

%add_graduation_data (dsn_in = hst.stu_v01, dsn_out = hst.stu_v02);

proc print data = hst.stu_v02 noobs;
	title "Mock students with most-recent graduation discharge (as of current_FDOS)";
run;
