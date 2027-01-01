suppressMessages(pkgload::load_all(Sys.getenv("T"), quiet=TRUE, helpers=FALSE)); a <- commandArgs(TRUE); P <- Sys.getenv("P"); N <- as.integer(a[3])
ids <- seq(as.integer(a[1]), N-1, by=as.integer(a[2])); con <- file(file.path(P,paste0("fz_r.",a[1])),"w")
for (i in ids) { w <- 0; r <- tryCatch(withCallingHandlers({x <- .ms_read_resource_csv(file.path(P,"fz",paste0(i,".csv")), NULL); list(i=i,s="read",n=I(names(x)),c=unname(lapply(x,function(v){v[is.na(v)] <- "";I(v)})))}, warning=function(e){w <<- w+1;invokeRestart("muffleWarning")}, message=function(e) invokeRestart("muffleMessage")), error=function(e) list(i=i,s="stop",m=conditionMessage(e))); r$w <- w
 writeLines(jsonlite::toJSON(r,auto_unbox=TRUE),con,useBytes=TRUE) }
close(con)
