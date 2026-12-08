library(data.table)
library(XLConnect)
library(huxtable)
library(dplyr)
library(magick)

args <- commandArgs(trailingOnly=TRUE)
if (length(args)==0) stop("At least one input file must be specified", call.=FALSE)

fname <- args[1]

wb <- loadWorkbook(fname)
dt <- data.table(readWorksheet(wb,getSheets(wb)[1]))
dt[is.na(dt)] <- 0 

fname <- sub('\\.xls$', '', basename(fname)) 

MD.index <- 1:(which(dt$Card=="MD")-1)
SB.index <- (which(dt$Card=="SB")+1):nrow(dt)

x <- dt[c(MD.index,SB.index),-(1:2)]
hc <- hclust(dist(t(x)))
dt <- dt[,c(1:2,hc$order+2),with=F]

dt <- dt[rowSums(dt[,-(1:2)])!=0,]
MD.index <- 1:(which(dt$Card=="MD")-1)
SB.index <- (which(dt$Card=="SB")+1):nrow(dt)

x <- dt[c(MD.index),-(1:2)]
MD.hc <- MD.index[hclust(dist(x))$order]
x <- dt[c(SB.index),-(1:2)]
SB.hc <- SB.index[hclust(dist(x))$order]
dt <- dt[c(MD.hc,SB.index[1]-(2:1),SB.hc)]

ht <- as_huxtable(dt,add_colnames = TRUE)
ht[1,1] <- NA
ht[ht==0] <- NA
ht <- ht[,-2]
ht <- ht[!(ht$Card %in% c("MD","SB")),]

ht <- ht %>%  set_background_color(everywhere, evens, grey(.9)) %>% 
  set_bold(1, everywhere, TRUE) %>%
  set_bold(everywhere, 1, TRUE) %>%
  set_align("centre") %>%
  set_align(everywhere,1,"right") %>%
  set_rotation(1,everywhere,90) %>% 
  set_row_height(1,"50pt") %>%
  set_valign(1,everywhere,"middle") %>%
  set_bottom_border(1:(nrow(ht)-1),everywhere,1) %>%
  set_bottom_border_color( grey(.8) ) %>%
  set_bottom_border(tail(MD.index,1)+1,everywhere,5)

lt <- paste0("\\documentclass[convert]{standalone}","\\pagestyle{empty}",
             "\\nonstopmode",
             report_latex_dependencies(as_string = T,quiet = T),
             "\\usepackage[paperwidth=20in,paperheight=7in,noheadfoot,margin=1in]{geometry}",
             "\\begin{document}", to_latex(ht),"\\end{document}",sep="\\n")
lt <- gsub("NA","0pt",lt)
cat(lt,file=paste0("/tmp/",fname,".tex"))

cmds <- list(
    paste("pdflatex -shell-escape",paste0("/tmp/",fname,".tex")),
    paste("mogrify","-background","white","-flatten",paste0("/tmp/",fname,".png")),
    paste("mogrify","-trim",paste0("/tmp/",fname,".png"))
    )
cwd <- getwd()
setwd("/tmp")
lapply(cmds,function(cmd) invisible(system(cmd)))
setwd(cwd)

img <- image_read(paste0("/tmp/",fname,".png"))
img.info <- image_info(img)

print.img.stats <- function(img.info){
    print(paste("Height:",img.info$height))
    print(paste("Width:",img.info$width))
    print(paste("Height:Width ratio:",img.info$height / img.info$width))
}

print.img.stats(img.info)
if(img.info$height < img.info$width){
    print("Width more than height: rotating image")
    img <- image_rotate(img, 90)
    img.info <- image_info(img)
    print.img.stats(img.info)
}
if((img.info$height / img.info$width) > 1.4){
    print("Padding sides:")
    padding <- floor(img.info$height / 1.4) - img.info$width
    img <- image_border(img, "white", paste0(padding/2,"x"))
    img.info <- image_info(img)
    print.img.stats(img.info)
} else {
    print("Padding top & bottom:")
    padding <- floor(img.info$width * 1.4) - img.info$height
    img <- image_border(img, "white", paste0("x",padding/2))
    img.info <- image_info(img)
    print.img.stats(img.info)
}
print("Scaling image")
img <- image_scale(img,paste0("x",3.4*300))
img <- image_border(img, "black", paste0(ceiling(0.1*300/(2*1.4)),"x",0.1*300/2))
img.info <- image_info(img)
print.img.stats(img.info)

image_write(img, path = paste0(fname,".png"), format = "png")
cmd <- paste("convert",paste0(fname,".png"),"-quality","100",paste0(fname,".pdf"))
invisible(system(cmd))

lapply(paste0("/tmp/",fname,".",c("aux","log","tex","pdf","png")),file.remove)
