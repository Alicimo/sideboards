#!/usr/bin/env bash

for filename in ./guides/*.xls; do
    Rscript SB.guide.printer.R $filename
    basenam=${filename##*/}
    mv ${basenam%xls}* guides.printable/
done
