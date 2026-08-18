/* Adapted from "SAS Macros/calculate_grad_rates_by_subgroup.sas"
   (eashton/transfer_auto_appeal). The macro itself has no external library
   dependency -- it operates purely on whatever &dsn_in already carries
   (the output of the earlier pipeline steps: add_demographic_flags,
   add_graduation_data, etc). Substitution: &dsn_in is recreated here as a
   small mock dataset with the columns the macro's own PROC SQL UNION ALL
   reads (grad_cohort_member, grad_discharge, diploma_type, grad_dbn,
   membership_desc, group_ethnic/group_econ/group_swd/group_lep), so the
   macro's real subgroup-aggregation and former-SWD/former-LEP inclusion-rule
   logic runs unmodified against synthetic students. */

libname hst (work);

%let current_year = 2022;

/* Assignment-per-row (rather than INPUT/datalines) avoids column-alignment
   ambiguity from the free-text subgroup labels (e.g. "Hispanic or Latino")
   that the macro's own group_ethnic/group_econ/group_swd/group_lep values
   carry -- this is scaffolding for the mock data only, not part of the
   macro under test. */
data hst.stu_v05;
	length grad_dbn $6 membership_desc $40 diploma_type $40 grad_discharge $2
	       group_ethnic $40 group_econ $30 group_swd $30 group_lep $30;
	grad_cohort_member = 1; grad_dbn = '84K101'; membership_desc = '2018 Total Cohort - 4 Year Outcome';
	diploma_type = 'Local Diploma'; grad_discharge = ' ';
	group_ethnic = 'Hispanic or Latino'; group_econ = 'Economic Disadvantage'; group_swd = ' '; group_lep = ' ';
	output;

	grad_cohort_member = 1; grad_dbn = '84K101'; membership_desc = '2018 Total Cohort - 4 Year Outcome';
	diploma_type = ' '; grad_discharge = ' ';
	group_ethnic = 'Black or African American'; group_econ = ' '; group_swd = 'Students with Disabilities'; group_lep = ' ';
	output;

	grad_cohort_member = 1; grad_dbn = '84K101'; membership_desc = '2018 Total Cohort - 4 Year Outcome';
	diploma_type = 'Regents Diploma'; grad_discharge = ' ';
	group_ethnic = 'White'; group_econ = ' '; group_swd = ' '; group_lep = 'Limited English Proficient';
	output;

	grad_cohort_member = 1; grad_dbn = '84K101'; membership_desc = '2018 Total Cohort - 4 Year Outcome';
	diploma_type = ' '; grad_discharge = ' ';
	group_ethnic = 'Asian or Pacific Islander'; group_econ = ' '; group_swd = ' '; group_lep = 'Former LEP';
	output;

	grad_cohort_member = 1; grad_dbn = '84K420'; membership_desc = '2018 Total Cohort - 4 Year Outcome';
	diploma_type = 'Local Diploma'; grad_discharge = ' ';
	group_ethnic = 'Hispanic or Latino'; group_econ = 'Economic Disadvantage'; group_swd = 'Former SWD'; group_lep = ' ';
	output;
run;

%calculate_grad_rates_by_subgroup (dsn_out = hst.grad_rate_by_subgroup, dsn_in = hst.stu_v05);

proc sort data = hst.grad_rate_by_subgroup;
	by dbn supergroup;
run;

proc print data = hst.grad_rate_by_subgroup noobs;
	title "Mock graduation rates by subgroup";
run;
