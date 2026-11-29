source("backend/ae_analysis.R", encoding="UTF-8")

ae <- data.frame(
  USUBJID=c("01","01","02","03","04"),
  TRT01A=c("A","A","A","B","B"),
  AEDECOD=c("Headache","Headache","Nausea","Headache","Rash"),
  AETOXGR=c(2,3,1,4,2), AEREL=c("Y","Y","N","Y","Y"),
  TRTEMFL="Y", AESER=c("N","Y","N","N","N"),
  AEACN=c("DOSE REDUCED","DOSE REDUCED","DOSE NOT CHANGED","DRUG WITHDRAWN","DOSE NOT CHANGED"),
  AESDTH="N", stringsAsFactors=FALSE)
adsl <- data.frame(USUBJID=c("01","02","03","04","05"),
  TRT01A=c("A","A","B","B","B"), SAFFL="Y", stringsAsFactors=FALSE)
cfg <- list(group="TRT01A",term="AEDECOD",grade="AETOXGR",relation="AEREL",relation_values="Y",
  emergent="TRTEMFL",emergent_values="Y",serious="AESER",serious_values="Y",action="AEACN",
  death="AESDTH",death_values="Y",threshold=20,grade_cutoff=3,adsl_group="TRT01A",
  adsl_filter="SAFFL",adsl_filter_value="Y",title="AE test")

result <- ae_analysis(ae,cfg,adsl)
bad_cfg <- cfg; bad_cfg$relation_values <- character()
bad <- tryCatch({validate_ae(ae,adsl,bad_cfg);NULL},error=identity)
stopifnot(inherits(bad,"input_error"),bad$field=="ae-relation-values")
stopifnot(length(result$headers)==4L)
stopifnot(grepl("N=2",result$headers[[1]]),grepl("N=3",result$headers[[3]]))
headache <- Filter(function(x)x$label=="Headache",result$rows)[[1]]
stopifnot(identical(unlist(headache$values),c("1 (50.0)","1 (50.0)","1 (33.3)","1 (33.3)")))
stopifnot(result$rows[[1]]$label=="任何治疗相关不良事件")
stopifnot(identical(unlist(result$rows[[1]]$values),c("1 (50.0)","1 (50.0)","2 (66.7)","1 (33.3)")))

# ADSL-only subjects remain in the denominator even though they have no AE records.
stopifnot(grepl("2 (66.7)",result$rows[[1]]$values[[3]],fixed=TRUE))
cat("AE analysis tests passed\n")
