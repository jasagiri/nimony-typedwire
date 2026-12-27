#!/bin/bash
perl=${PREFIX:?}/perl/env/bin/perl
"$perl" main.pl || exit 1
"$perl" do.pl
