.libPaths(c(normalizePath('.r-library'),.libPaths()))
source('backend/survival_analysis.R',encoding='UTF-8')
cfg <- list(endpoint='PARAMCD',endpoints=list('OS','PFS'),time='AVAL',censor='CNSR',group='TRT01P',
 reference='Control',comparison='Treatment',event_value='0',censor_values=list('1'),source_unit='DAYS',display_unit='MONTHS',
 continuous=list('ADSL:AGE'),categorical=list('ADSL:SEX'),population_var='',record_var='')
tte <- read.csv('data/demo_adtte.csv',stringsAsFactors=FALSE)
adsl <- read.csv('data/demo_adsl.csv',stringsAsFactors=FALSE)
r <- survival_analysis(tte,cfg,adsl)
stopifnot(length(r$endpoints)==2,all(vapply(r$endpoints,function(e)e$n==240,logical(1))))
for(ep in r$endpoints) {
 stopifnot(length(ep$models)==1,ep$models[[1]]$status=='ok')
 z <- prepare_survival(tte,cfg,adsl)$data
 z <- z[as.character(z$PARAMCD)==ep$endpoint,,drop=FALSE]
 z$AGE <- z[['ADSL:AGE']]; z$SEX <- z[['ADSL:SEX']]
 fit <- survival::coxph(survival::Surv(.time,.event)~.arm+AGE+SEX,data=z,ties='efron')
 stopifnot(isTRUE(all.equal(ep$models[[1]]$coefficients[[1]]$hr,unname(exp(coef(fit)[1])),tolerance=1e-10)))
 stopifnot(sum(vapply(ep$curves,function(c)c$risk[[1]],integer(1)))==ep$n)
 stopifnot(all(vapply(ep$curves,function(c)all(diff(unlist(c$survival))<=1e-12),logical(1))))
}
# Small hand-checkable KM, events at t=1 and t=3 with a censor at t=2.
x <- data.frame(USUBJID=letters[1:6],PARAMCD='OS',TRT01P=rep(c('A','B'),each=3),AVAL=c(1,2,3,1,2,3),CNSR=c(0,1,0,1,0,1),AVALU='DAYS',AGE=c(20,30,40,20,30,40))
c <- cfg;c$endpoints<-list('OS');c$reference<-'A';c$comparison<-'B';c$continuous<-list('AGE');c$categorical<-list();c$display_unit<-'DAYS'
s <- survival_analysis(x,c)
stopifnot(isTRUE(all.equal(unlist(s$endpoints[[1]]$curves[[1]]$survival),c(1,2/3,2/3,0))))
check <- function(data,config,field) {
 e<-tryCatch({prepare_survival(data,config);NULL},error=identity)
 stopifnot(inherits(e,'input_error'),e$field==field)
}
check(rbind(x,x[1,]),c,'sv-record')
y<-x;y$CNSR[1]<-2;check(y,c,'sv-event')
y<-x;y$AVAL[1]<- -1;check(y,c,'sv-time')
y<-x;y$AVALU<-'MONTHS';check(y,c,'sv-unit')
y<-x;y$CNSR<-1
none<-survival_analysis(y,c);stopifnot(none$endpoints[[1]]$models[[1]]$status=='unavailable')
# Missing covariates affect adjusted Cox only.
adsl$AGE[1:50]<-NA_real_
r2<-survival_analysis(tte,cfg,adsl)
stopifnot(r2$endpoints[[1]]$models[[1]]$excluded>0)
dir.create('runtime/survival-check',recursive=TRUE,showWarnings=FALSE)
export_survival(r,'runtime/survival-check')
jsonlite::write_json(r,'runtime/survival-check/result.json',auto_unbox=TRUE,na='null',digits=12)
cat('PASS: hand-calculated KM, direct Cox parity, risk counts, duplicate records, censor codes, time/unit validation, no-event models, missing covariates, export.\n')
