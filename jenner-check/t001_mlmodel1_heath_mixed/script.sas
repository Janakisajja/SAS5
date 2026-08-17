/* Adapted from MLmodel1.sas (Janakisajja/SAS5).
   Original reads Heath data.xlsx via a FILESRVC FILENAME pointing at
   '/YOURDIRECTORY' and starts with a %deltable(table=work.import) macro
   call from the author's personal macro library. Here we substitute an
   inline DATALINES sample carrying the same columns (Heathland_site,
   Treatment, Block, Shoot_cm_2009), drawn from the same 2-site x
   4-treatment corner of the design as the shipped Heath data.xlsx (site
   names use an underscore placeholder in DATALINES and are restored to
   their original "Lueneburg Heath" / "Nemitz Heath" spelling right after
   read). The treatment recode (Drought/NoDrought, N_Fert/No_N_Fert) and
   the "Mixed model covering one year alone" PROC MIXED step — the repo's
   core statistical model — run unmodified below. */

data WORK.IMPORT;
	length Heathland_site $20 Treatment $8;
	input Heathland_site $ Treatment $ Block Shoot_cm_2009;
	datalines;
Lueneburg_Heath Control 1 2.89
Nemitz_Heath Control 1 3.09
Lueneburg_Heath D 1 3.04
Nemitz_Heath D 1 3.27
Lueneburg_Heath N 1 2.32
Nemitz_Heath N 1 4.95
Lueneburg_Heath DN 1 2.15
Nemitz_Heath DN 1 3.91
Lueneburg_Heath Control 2 2.68
Nemitz_Heath Control 2 3.95
Lueneburg_Heath D 2 3.70
Nemitz_Heath D 2 4.08
Lueneburg_Heath N 2 3.73
Nemitz_Heath N 2 5.74
Lueneburg_Heath DN 2 2.37
Nemitz_Heath DN 2 3.55
;
run;

/* Restore the site names and the '+' in the D+N treatment code exactly
   as they appear in the original workbook (DATALINES tokens can't carry
   embedded spaces or a bare '+' cleanly). */
data WORK.IMPORT;
	set WORK.IMPORT;
	if Heathland_site = 'Lueneburg_Heath' then Heathland_site = 'Lueneburg Heath';
	if Heathland_site = 'Nemitz_Heath' then Heathland_site = 'Nemitz Heath';
	if Treatment = 'DN' then Treatment = 'D+N';
run;

proc sql noprint;
	create table work.filter as select * from WORK.IMPORT
		where(Shoot_cm_2009 NE .);
quit;

ods noproctitle;
ods graphics / imagemap=on;

/*Recode values*/
data work.wide;
	set work.filter;
	Drought = treatment;
	select (treatment);
		when ('Control') Drought='NoDrought';
		when ('D') Drought='Drought';
		when ('N') Drought='NoDrought';
		when ('D+N') Drought='Drought';
		otherwise Drought=treatment;
	end;
	N_Fert = treatment;
	select (N_Fert);
		when ('Control') N_Fert='No_N_Fert';
		when ('D') N_Fert='No_N_Fert';
		when ('N') N_Fert='N_Fert';
		when ('D+N') N_Fert='N_Fert';
		otherwise N_Fert=treatment;
	end;
run;

proc print data=work.wide;
	title "Recoded Drought / N_Fert factors";
run;

/*Mixed model covering one year alone.*/
proc mixed data=WORK.WIDE method=reml plots=(residualPanel) alpha=0.05;
	class Heathland_site Treatment Drought Block N_Fert;
	model Shoot_cm_2009=Drought N_Fert Drought*N_Fert /;
	random Intercept Block / type=VC subject=Heathland_site;
run;
