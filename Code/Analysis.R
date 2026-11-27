#1 Clear environment, console, and plots
#2 Load packages 
#3 Dynamic path
#4 Clean data 
#5 Figure 
#6 Table


#1 Clear environment, console, and plots
    rm(list=ls()); cat("\014"); graphics.off()


#2 Load packages
    pkgs=c('this.path',  #dynamic folder references # nolint
           'rio',        #import data (xlsx, sav, csv, ...)
           'mgcv',       #GAM models
           'plotrix',    #text with background in graph
           'sandwich',   #robust SE
           'lmtest',     #robust SE
           "wesanderson")     #nice color palette
    missing=pkgs[!pkgs %in% rownames(installed.packages())]
    if (length(missing)) install.packages(missing, repos='https://cloud.r-project.org')
    invisible(lapply(pkgs, library, character.only=TRUE))


#3 Dynamic path
  RB=dirname(this.dir())
  raw_path=paste0(RB,"/Data/Raw/")
  clean_path=paste0(RB,"/Data/Clean/")
  fig_path=paste0(RB,"/Output/Figures/")
  table_path=paste0(RB,"/Output/Tables/")

  fp=file.path(raw_path, 'cancer-medicine-approvals.csv')
  df=read.csv(fp, check.names=FALSE, fileEncoding="latin1")   #rio misreads this file's header


#4 Clean data
  df=df[trimws(df$Name)!="", ]                                 #drop blank trailing rows
  df$date=as.Date(df$Date, "%m/%d/%Y")
  df$year=as.integer(format(df$date, "%Y"))

  #Overall survival = at least one primary end point of any trial is OS
    ep_cols=grep("primary enpoint", names(df), value=TRUE)
    df$os=apply(df[ep_cols], 1, function(r) any(grepl("overall survival", r, ignore.case=TRUE)))

  #Approvals per year, earliest to most recent (years with no approvals count as 0)
    years=min(df$year):max(df$year)
    n_os =as.vector(table(factor(df$year[ df$os], levels=years)))
    n_sur=as.vector(table(factor(df$year[!df$os], levels=years)))


#5 Figure
  #Figure 1: Approvals by primary efficacy end point
    col_os =wes_palette("FrenchDispatch")[2]   #red
    col_sur=wes_palette("FrenchDispatch")[4]   #teal

    fig1=function() {
      par(mar=c(6, 4, 3, 8.5), las=1, mgp=c(2.6, 0.6, 0), tcl=-0.3, family="sans")
      yticks=pretty(c(0, n_os, n_sur))
      plot(NA, xlim=range(years), ylim=range(yticks), axes=FALSE, xlab="", ylab="")
      abline(h=yticks, col="gray90", lwd=0.8)
      axis(1, at=years, labels=FALSE, col="gray60", lwd=0.8)       #a tick for every year
      text(years, par("usr")[3] - 0.07*diff(par("usr")[3:4]), years,
           srt=45, adj=c(1, 1), xpd=TRUE, cex=0.75, col="gray25") #every year as a label, tilted
      axis(2, at=yticks, col=NA, col.axis="gray25")
      mtext("Year of approval", side=1, line=3.4, col="gray25")
      mtext("Number of approvals", side=2, line=2.6, las=0, col="gray25")

      #Lines with a filled circle at every year (white ring keeps overlapping points apart)
        lines (years, n_sur, col=col_sur, lwd=2.5)
        lines (years, n_os,  col=col_os,  lwd=2.5)
        points(years, n_sur, pch=21, bg=col_sur, col="white", lwd=1, cex=1.3)
        points(years, n_os,  pch=21, bg=col_os,  col="white", lwd=1, cex=1.3)

      #Direct labels at the end of each line, pushed apart if they would overlap
        y_end=c(os=n_os[length(years)], sur=n_sur[length(years)])
        gap=0.12*diff(range(yticks))
        if (abs(diff(y_end)) < gap) {
          up=if (y_end["os"] >= y_end["sur"]) 1 else -1
          y_end=mean(y_end) + c(up, -up)*gap/2
        }
        text(max(years)+0.6, y_end, c("Overall\nsurvival", "Surrogates\nonly"),
             adj=0, xpd=TRUE, col="gray15", cex=0.9)

      title("Approvals by primary efficacy end point", adj=0, line=1.2, font.main=1, cex.main=1.15)
      mtext(paste0(max(years), " covers approvals up to ", format(max(df$date), "%d %B %Y"), "."),
            side=1, line=4.9, adj=0, cex=0.75, col="gray40")
    }

    pdf(file.path(fig_path, "Figure 1 - Approvals by end point.pdf"), width=9, height=4.8); fig1(); invisible(dev.off())
    png(file.path(fig_path, "Figure 1 - Approvals by end point.png"), width=9, height=4.8, units="in", res=300); fig1(); invisible(dev.off())
    if (interactive()) fig1()


#6 Table