/* Adapted from "QSDB Step2 Crops COUNTY revenue 20220312.sas"
   (USDA-REE-ERS/MTED-crop-yields-climate-efficiency).
   Original merges county-level PRODUCTION (VALUE1) with state/national
   marketing-year prices (MARKETING_YEAR_PRICES2) across several hundred
   lines of MERGE/PROC SORT staging (COUNTY_PRODUCTION_1 through
   COUNTY_REVENUE_4), then applies a commodity-specific unit-conversion
   formula to get county REVENUE. This bundle mocks the COUNTY_REVENUE_4
   staging output directly (skipping the merge chain, which needs the full
   Step1+Step2 pipeline to populate) and runs the REVENUE calculation and its
   surrounding PROC FREQ / PROC MEANS summaries unmodified. */

/* Start timer */
%let _timer_start = %sysfunc(datetime());

options source2 ls=80 ps=60 formchar="|----|+|---+=|-/\<>*";
Title 'NASS QSBD Saleem SHAIK - March, Oct 2021';

/* Mock of COUNTY_REVENUE_4 — county PRODUCTION (VALUE1) merged with a
   marketing-year price (MARKETING_YEAR_PRICES2), shaped like the real
   staging dataset just before the REVENUE calculation */
data COUNTY_REVENUE_4;
	length Merge_cous $30 Merge_cost $30 AGG_LEVEL_DESC $10
	       COMMODITY_GROUP $30 COMMODITY_DESC $20 CLASS_DESC $20
	       UTIL_PRACTICE_DESC $30 STATE_NAME $20 COUNTY_NAME $20
	       UNIT_DESC $15 PRICES_unit_st $15;
	input COMMODITY_DESC $ CLASS_DESC $ UTIL_PRACTICE_DESC $
	      STATE_FIPS_CODE STATE_NAME $ COUNTY_CODE COUNTY_NAME $
	      YEAR VALUE1 UNIT_DESC $ MARKETING_YEAR_PRICES2;
	AGG_LEVEL_DESC = 'COUNTY';
	Merge_cous = 'CO_production and US_prices';
	Merge_cost = 'CO_production and ST_prices';
	PRICES_unit_st = '$ / BU';
	datalines;
CORN ALL_CLASSES GRAIN 19 IOWA 85 GRUNDY 2019 2621040 BU 3.56
CORN ALL_CLASSES GRAIN 19 IOWA 85 GRUNDY 2020 2450000 BU 3.20
SORGHUM ALL_CLASSES GRAIN 20 KANSAS 91 RENO 2019 890000 BU 3.10
SUNFLOWER ALL_CLASSES ALL_UTIL 38 NORTH_DAKOTA 15 BURLEIGH 2019 178000 LB 0.19
CANOLA ALL_CLASSES ALL_UTIL 38 NORTH_DAKOTA 15 BURLEIGH 2019 245000 LB 0.22
COTTON UPLAND ALL_UTIL 48 TEXAS 59 CROSBY 2019 41500 480_LB_BALES 0.68
SOYBEANS ALL_CLASSES ALL_UTIL 19 IOWA 85 GRUNDY 2019 981000 BU 8.57
;
run;

/*************************************************************/
/*************************************************************/
data COUNTY_REVENUE_5 COUNTY_REVENUE_5_998;
	set COUNTY_REVENUE_4;
	if COMMODITY_DESC IN ('SORGHUM') then
		REVENUE=(VALUE1/1.786)*MARKETING_YEAR_PRICES2; else
	if COMMODITY_DESC IN ('SUNFLOWER', 'CANOLA', 'SAFFLOWER') then
		REVENUE=(VALUE1/100)*MARKETING_YEAR_PRICES2; else
	if COMMODITY_DESC IN ('COTTON') then
		REVENUE=(VALUE1*480)*MARKETING_YEAR_PRICES2; else
	REVENUE=(VALUE1)*MARKETING_YEAR_PRICES2;
	if COUNTY_CODE=998 then output COUNTY_REVENUE_5_998;
	else output COUNTY_REVENUE_5;
run;
data COUNTY_REVENUE_5_check;
	set COUNTY_REVENUE_5;
	where COMMODITY_DESC IN ('SORGHUM', 'SUNFLOWER',
	'CANOLA', 'SAFFLOWER', 'COTTON');
run;

proc freq data=COUNTY_REVENUE_4;
table COMMODITY_DESC*(UNIT_DESC CLASS_DESC UTIL_PRACTICE_DESC)/norow nocol nocum nopercent out=FreqCount outexpect sparse;
run;
proc freq data=COUNTY_REVENUE_4;
table COUNTY_CODE*COMMODITY_DESC/norow nocol nocum nopercent out=FreqCount2 outexpect sparse;
run;

proc print data=COUNTY_REVENUE_5 noobs label;
	title 'County-level REVENUE after commodity-specific unit conversion';
	var COMMODITY_DESC STATE_NAME COUNTY_NAME YEAR
	    VALUE1 UNIT_DESC MARKETING_YEAR_PRICES2 REVENUE;
run;

proc means data=COUNTY_REVENUE_5 mean sum noprint;
class COMMODITY_DESC;
types COMMODITY_DESC;
var REVENUE;
output out=sumstat_revenue mean=mean_revenue sum=sum_revenue;
run;
data sumstat_revenue_a; set sumstat_revenue; where _TYPE_=1; run;

proc print data=sumstat_revenue_a noobs label;
	title 'Mean/sum county REVENUE by commodity';
	var COMMODITY_DESC mean_revenue sum_revenue;
run;

/*************************************************************/
/*************************************************************/


/* Stop timer */
data _null_;
  dur = datetime() - &_timer_start;
  put 30*'-' / ' TOTAL DURATION:' dur time13.2 / 30*'-';
run;
