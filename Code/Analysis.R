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
  #Table 1: Approval characteristics by period, solid cancers, 2006-2025
    #Solid cancers only: drop haematological sites, and lymphomas/leukaemias/myelomas filed under a solid site
      heme_loc=c("Bone marrow", "Blood", "Lymph nodes", "Bone marrow / blood", "Bone marrow / lymph nodes",
                 "Bone marrow / skin", "Multiple organs (post-transplant)")
      heme_ind="lymphoma(?! kinase)|leuka?emia|myeloma"                #"(?! kinase)" keeps ALK-positive lung cancer
      tb=df[df$year %in% 2006:2025 & !df$`Cancer location treated` %in% heme_loc &
            !grepl(heme_ind, df$Indication, ignore.case=TRUE, perl=TRUE), ]
      tb$period=cut(tb$year, c(2005, 2010, 2015, 2020, 2025),
                    labels=c("2006--2010", "2011--2015", "2016--2020", "2021--2025"))

    #Cancer location: group the dataset's sites (anything not listed is "Other locations")
      loc_map=list("Lung"            =c("Lung"),
                   "Genitourinary"   =c("Kidney", "Bladder", "Bladder / urinary tract", "Prostate"),
                   "Gastrointestinal"=c("Oesophagus", "Stomach", "Colon", "Colon and rectum", "Liver", "Pancreas",
                                        "Biliary tract", "Gastrointestinal", "Gastrointestinal tract",
                                        "Stomach / gastro-oesophageal junction", "Oesophagus / gastro-oesophageal junction",
                                        "Stomach / oesophagus / gastro-oesophageal junction",
                                        "Stomach, small intestine, biliary tract"),
                   "Breast"          =c("Breast"),
                   "Skin"            =c("Skin"),
                   "Gynecological"   =c("Ovary", "Ovary / fallopian tube / peritoneum", "Endometrium", "Cervix"),
                   "Endocrine"       =c("Thyroid", "Adrenal gland"),
                   "Head and neck"   =c("Head and neck", "Nasopharynx"),
                   "Tumor agnostic"  =c("Tumour agnostic"))
      loc=stack(loc_map)
      tb$location=as.character(loc$ind[match(tb$`Cancer location treated`, loc$values)])
      tb$location[is.na(tb$location)]="Other locations"

    #Cancer type: curative = adjuvant, neoadjuvant, early-stage, resectable or after-chemoradiotherapy setting
      lab=gsub("\\s+", " ", paste(tb$Indication, tb$`Full label`))
      cur_rx=paste("adjuvant treatment|neoadjuvant|following surgery|(following|with) adjuvant chemotherapy",
                   "early breast cancer|early[- ]stage|complete (tumour )?resection|\\bresectable",
                   "not progressed[^.]*chemoradi|with chemoradi", sep="|")
      tb$type=ifelse(grepl(cur_rx, lab, ignore.case=TRUE, perl=TRUE), "Curative", "Advanced")

    #Trial phase and design across all trials of an approval: highest phase (1/2 counts as 2), randomized if any trial is
      ph=apply(tb[grep(" phase$", names(tb))], 1, paste, collapse=" ")
      tb$phase=ifelse(grepl("Phase [0-9/]*3", ph), "3", ifelse(grepl("Phase [0-9/]*2", ph), "2",
               ifelse(grepl("Phase 1", ph), "1", NA)))
      dz=apply(tb[grep(" design$", names(tb))], 1, paste, collapse=" ")
      tb$design=ifelse(grepl("(^| )Randomized", dz), "Randomized clinical trial",
                ifelse(grepl("Single-arm|Non-randomized", dz), "Single-arm trial", NA))

    #Primary end points across all trials (an approval can fall in several groups)
      ep_rx=c("Overall survival"                 ="overall survival",
              "Progression-free survival"        ="progression[- ]free survival",
              "Objective response rate"          ="objective response|overall response",
              "Other curative setting end points"="(disease|event|recurrence|relapse|metastasis)[- ]free survival|pathological (complete )?response")
      ep_grp=function(e) { k=which(sapply(ep_rx, grepl, e, ignore.case=TRUE)); if (length(k)) names(ep_rx)[k[1]] else "Other unique end points" }
      eps=lapply(seq_len(nrow(tb)), function(i) { e=trimws(unlist(tb[i, ep_cols])); e[!is.na(e) & !e %in% c("", "N/A")] })
      grp=lapply(eps, function(e) unique(vapply(e, ep_grp, "")))
      ep_hit=sapply(c(names(ep_rx), "Other unique end points"), function(g) sapply(grp, function(x) g %in% x))

      #Footnote lists: each distinct end point in a group, most frequent first
        ep_list=function(g) {
          e=unlist(eps); e=e[vapply(e, ep_grp, "")==g]
          ab=ifelse(grepl("\\(([^ )]+)\\)", e), sub("^[^(]*\\(([^ )]+)\\).*", "\\1", e), sub(" \\(.*", "", e))
          key=sub("s$", "", tolower(gsub("[^A-Za-z0-9]", "", ab)))      #abbreviation (or name) merges spelling variants
          e=e[!duplicated(key)][order(-table(key)[key[!duplicated(key)]])]
          e=gsub("(\\([^ )]*\\))|\\b([A-Z])(?=[a-z])", "\\1\\L\\2", e, perl=TRUE)   #lower case, (abbreviations) kept
          e=paste(gsub("([%&#_$])", "\\\\\\1", e), collapse="; ")
          paste0(toupper(substr(e, 1, 1)), substring(e, 2))
        }

    #Rows: one logical column per category; "Not reported" only appears when data are missing
      flag=function(v, lv) sapply(lv, function(l) v %in% l)
      nr=function(m, v) if (anyNA(v)) cbind(m, "Not reported"=is.na(v)) else m
      colnames(ep_hit)=c(names(ep_rx)[1:3], "Other curative setting end points\\tnote{d}", "Other unique end points\\tnote{e}")
      sec=list("Cancer location treated"                        =flag(tb$location, c(names(loc_map), "Other locations")),
               "Cancer type"                                    =flag(tb$type, c("Advanced", "Curative")),
               "Trial phase"                                    =nr(flag(tb$phase, c("3", "2", "1")), tb$phase),
               "Trial design"                                   =nr(flag(tb$design, c("Randomized clinical trial", "Single-arm trial")), tb$design),
               "Trial primary efficacy end point\\tnote{c}"     =nr(ep_hit, ifelse(lengths(eps)>0, 1, NA)))

    #Cells: n (%) with the column n as denominator, 0 without a percentage
      col_n=c(table(tb$period), Total=nrow(tb))
      cell=function(hit) { n=c(table(tb$period[hit]), sum(hit)); ifelse(n==0, "0", sprintf("%d (%.1f)", n, 100*n/col_n)) }
      trow=function(lab, hit) paste0("\\quad ", lab, " & ", paste(cell(hit), collapse=" & "), " \\\\")
      body=unlist(lapply(seq_along(sec), function(i) c(if (i>1) "\\addlinespace",
                    paste0("\\multicolumn{6}{@{}l}{", names(sec)[i], "} \\\\"),
                    mapply(trow, colnames(sec[[i]]), asplit(sec[[i]], 2)))))

      tex=c("% Requires \\usepackage{booktabs,threeparttable}",
            "\\begin{table}[htbp]", "\\centering", "\\small", "\\begin{threeparttable}",
            paste0("\\caption{Cancer Medicines Approved by the European Medicines Agency for Solid Cancer Indications, 2006--2025 (N = ", nrow(tb), ")}"),
            "\\label{tab:approvals}",
            "\\begin{tabular}{@{}lccccc@{}}", "\\toprule",
            " & \\multicolumn{5}{c}{No. (\\%)} \\\\", "\\cmidrule(l){2-6}",
            paste0("Category & ", paste(names(col_n), collapse=" & "), " \\\\"),
            paste0(" & ", paste0("(\\textit{n} = ", col_n, ")", collapse=" & "), " \\\\"),
            "\\midrule", body, "\\bottomrule", "\\end{tabular}",
            "\\begin{tablenotes}[flushleft]", "\\footnotesize",
            "\\item[c] Primary end points of all trials supporting the approval. An approval can count in more than one end point row, so these percentages can sum to more than 100\\%. The denominator is the number of approvals.",
            paste0("\\item[d] ", ep_list("Other curative setting end points"), "."),
            paste0("\\item[e] ", ep_list("Other unique end points"), "."),
            "\\end{tablenotes}", "\\end{threeparttable}", "\\end{table}")
      writeLines(tex, file.path(table_path, "Table 1 - Approval characteristics.tex"))