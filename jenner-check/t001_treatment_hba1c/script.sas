/* mock input standing in for the xlsx sheets read by %pim */
libname Treat ".";

data Treat.ADSL;
input SUBJID $ TRTP $ WGTBL WGTBLU $ HGTBL HGTBLU $;
datalines;
S01 DrugA 154 lb 1.75 m
S02 DrugA 70 kg 170 m
S03 DrugB 198 lb 1.82 m
S04 DrugB 82 kg 1.68 m
S05 DrugA 143 lb 1.60 m
S06 DrugB 75 kg 1.77 m
;
run;

data Treat.ADLB;
infile datalines dlm=',' dsd truncover;
length SUBJID $8 TRTP $8 PARAMCD $8 ANL01FL $1 AVISIT $20;
input SUBJID TRTP PARAMCD VISITNUM ANL01FL AVISIT AVAL;
datalines;
S01,DrugA,C64849B,5,Y,Visit 05 (Week 4),8.1
S01,DrugA,C64849B,10,Y,Visit 10 (Week 12),7.4
S01,DrugA,C64849B,10,Y,Visit 10 (Week 12),7.2
S02,DrugA,C64849B,5,Y,Visit 05 (Week 4),7.9
S02,DrugA,C64849B,10,Y,Visit 10 (Week 12),7.0
S03,DrugB,C64849B,5,Y,Visit 05 (Week 4),8.4
S03,DrugB,C64849B,10,Y,Visit 10 (Week 12),7.9
S04,DrugB,C64849B,5,Y,Visit 05 (Week 4),8.0
S04,DrugB,C64849B,10,Y,Visit 10 (Week 12),7.6
S05,DrugA,C64849B,5,Y,Visit 05 (Week 4),7.7
S05,DrugA,C64849B,10,Y,Visit 10 (Week 12),6.9
S06,DrugB,C64849B,5,Y,Visit 05 (Week 4),8.2
S06,DrugB,C64849B,10,Y,Visit 10 (Week 12),7.8
;
run;

/*converting the weight to kg*/
%macro check_weight(dsn=);
data &dsn.;
set &dsn.;
if WGTBLU="lb" then do;
 WGTBL=WGTBL*0.45;
 WGTBLU="kg";
  end;
run;
%mend check_weight;


%macro check_height(dsn=);
data &dsn.;
set &dsn.;
if HGTBLU="m" and HGTBL>2.5 then HGTBL=HGTBL*0.01;
run;
%mend check_height;


%macro preprocessing_ex1(dsn=);
data Treat.ADLB_ex1;
set &dsn.;
where PARAMCD="C64849B" and (VISITNUM=10 and ANL01FL="Y");
run;
%mend preprocessing_ex1;


%macro preprocessing_ex2(dsn=);
data Treat.ADLB_ex2;
set &dsn.;
where PARAMCD="C64849B"and ANL01FL="Y" ;
run;
%mend preprocessing_ex2;


%macro remove_duplicate(dsn=);
proc sort data=&dsn. out=&dsn.; by SUBJID; run;
data &dsn.;
set &dsn.;
by SUBJID;
if last.SUBJID;
run;
%mend remove_duplicate;


%macro add_weeknumber(dsn=);
data &dsn.(drop=New_STR Weeknumber1);
set &dsn.;
weeknumber1=substr(AVISIT,15,3);
NEW_STR = transtrn(weeknumber1,')',trimn(''));
WeekNumber=input(NEW_STR,best.);
run;

%mend add_weeknumber;


%macro merge_tables(dsn1=,dsn2=,col=);
proc sort data=&dsn1. ;by &col.;run;
proc sort data=&dsn2. ;by &col.;run;
data Treat.dataEx1;
merge &dsn1. (in=a)
&dsn2. (in=b);
by &col.;
if a;
run;
%mend merge_tables;

%check_weight(dsn=Treat.ADSL);
%check_height(dsn=Treat.ADSL);

%preprocessing_ex1(dsn=Treat.ADLB);
%preprocessing_ex2(dsn=Treat.ADLB);

%remove_duplicate(dsn=Treat.ADLB_EX1);

%add_weeknumber(dsn=Treat.ADLB_EX2);

%merge_tables(dsn1=Treat.ADSL,dsn2=Treat.ADLB_EX1,col=SUBJID);

Data Treat.DataEx1;
set Treat.DataEx1;
rename AVAL=HbA1c ;
run;

proc print data=Treat.DataEx1; run;

proc sql;
create table Treat.New as
select mean(AVAL) as mean_AVAL ,TRTP, WEEKNUMBER  from Treat.ADLB_ex2 
 group by  TRTP , WeekNumber;
quit;

proc print data=Treat.New; run;

ods graphics / reset width=6.4in height=4.8in imagemap;

proc sgplot data=TREAT.NEW;
    title color=black "Treatment" color=blue;
	scatter x=WeekNumber y=mean_AVAL / group=TRTP;
	series x=WeekNumber y=mean_AVAL / group=TRTP;
	refline 6.5 / axis=y lineattrs=(thickness=2 color=green) label="6.5" ;
	refline 7.5 / axis=y lineattrs=(thickness=2 color=green) label="7.5" ;
	xaxis grid;
	yaxis grid;
run;

ods graphics / reset; 