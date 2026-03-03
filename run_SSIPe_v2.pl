#!/usr/bin/perl

###############################################################################
# SSIPe v2 - Modified to handle multi-chain PDB files
# 
# Changes from original:
# - Added -split parameter for specifying which chains to use for interface alignment
# - Automatically splits PDB for ialign while keeping full PDB for EvoEF
# - Uses short paths (/tmp/sp/) to work around IS-align 32-bit path length bug
#
# Original author: Xiaoqiang Huang (xiaoqiah@umich.edu)
# Modified by: Shad Nygren, Virtual Hipster Corporation (2026)
################################################################################

use strict;
use warnings;
use File::Basename;
use Cwd 'abs_path';
use File::Copy;

my $bin_path = dirname(abs_path(__FILE__));

my $run_ialign="$bin_path/bin/ssip/run_ialign.pl";
my $run_seqalign="$bin_path/bin/ssip/run_seqalign.pl";
my $get_ssip_score="$bin_path/bin/ssip/get_ssip_score.pl";
my $run_evoef="$bin_path/bin/evoef/run_evoef.pl";

use Benchmark qw(:hireswallclock);
my $starttime = Benchmark->new;

# INPUT-OPTIONS
my $pdb="complex.pdb";
my $mutList="mutList.txt";
my $forcefield="SSIPE";
my $isscore=0.5;
my $split="";  # New: chain pair for ialign (e.g., "A,B")

# Parse arguments
my %args;
for(my $i=0; $i<@ARGV; $i+=2){
  $args{$ARGV[$i]} = $ARGV[$i+1] if defined $ARGV[$i+1];
}

$pdb = $args{'-pdb'} if exists $args{'-pdb'};
$mutList = $args{'-mutlist'} if exists $args{'-mutlist'};
$forcefield = $args{'-forcefield'} if exists $args{'-forcefield'};
$isscore = $args{'-isscore'} if exists $args{'-isscore'};
$split = $args{'-split'} if exists $args{'-split'};

unless(-f $pdb && -f $mutList) {
  print "SSIPe v2 - Binding affinity change prediction\n";
  print "Usage: run_SSIPe_v2.pl -pdb complex.pdb -mutlist mutList.txt -forcefield FF -isscore SCORE [-split A,B]\n";
  print "  FF: SSIPE, SSIP, or EVOEF\n";
  print "  -split: chain pair for interface alignment (required for multi-chain PDBs)\n";
  exit;
}

# CRITICAL: Copy PDB and mutList to current directory if they are absolute paths
# EvoEF generates output files relative to the PDB path, but writes them to CWD.
# Having the PDB in CWD ensures consistent behavior.
use File::Spec;
if(File::Spec->file_name_is_absolute($pdb)) {
  my $local_pdb = basename($pdb);
  unless(-f $local_pdb && abs_path($local_pdb) eq abs_path($pdb)) {
    copy($pdb, $local_pdb) or die "Cannot copy $pdb to $local_pdb: $!";
    print "Copied PDB to working directory: $local_pdb\n";
  }
  $pdb = $local_pdb;
}
if(File::Spec->file_name_is_absolute($mutList)) {
  my $local_mut = basename($mutList);
  unless(-f $local_mut && abs_path($local_mut) eq abs_path($mutList)) {
    copy($mutList, $local_mut) or die "Cannot copy $mutList to $local_mut: $!";
    print "Copied mutList to working directory: $local_mut\n";
  }
  $mutList = $local_mut;
}

# If split specified, create a 2-chain PDB for ialign
my $ialign_pdb = $pdb;
if($split ne "" && ($forcefield eq 'SSIPE' || $forcefield eq 'SSIP')) {
  my ($chainA, $chainB) = split(/,/, $split);
  $ialign_pdb = "split_${chainA}${chainB}.pdb";
  open(my $in, "<", $pdb) or die "Cannot open $pdb: $!";
  open(my $out, ">", $ialign_pdb) or die "Cannot write $ialign_pdb: $!";
  while(<$in>) {
    if(/^ATOM/ || /^HETATM/) {
      my $ch = substr($_, 21, 1);
      print $out $_ if($ch eq $chainA || $ch eq $chainB);
    }
    elsif(/^TER/ && length($_) > 21) {
      my $ch = substr($_, 21, 1);
      print $out $_ if($ch eq $chainA || $ch eq $chainB);
    }
    elsif(/^END/) {
      print $out $_;
    }
  }
  close $in;
  close $out;
  print "Created split PDB ($ialign_pdb) with chains $chainA,$chainB for interface alignment\n";
}

if($forcefield eq 'SSIPE'){
  `$run_ialign $ialign_pdb $isscore structure_align.out`;
  `$run_seqalign $ialign_pdb structure_align.out sequence_align.out`;
  `$get_ssip_score $mutList structure_align.out sequence_align.out $isscore ssip_score.txt`;
  `$run_evoef $pdb $mutList evoef_score.txt`;
  my $wssip=0.734;
  my $wevoef=0.341;
  my $offset=0.205;
  open FILE,"<$mutList";
  chomp(my @mutants=<FILE>);
  close FILE;
  open FILE,"<ssip_score.txt";
  chomp(my @ssipscores=<FILE>);
  close FILE;
  open FILE,"<evoef_score.txt";
  chomp(my @evoefscores=<FILE>);
  close FILE;
  open FILE,">result.txt";
  printf FILE "DDG     SSIPscore EvoEFscore mutations\n";
  for(my $i=0;$i<@mutants;$i++){
    if($evoefscores[$i]==0.0 and $ssipscores[$i]==0.0){
      printf FILE "%-7.3f %-9.3f %-10.3f %s\n",0.0,0.0,0.0,$mutants[$i];
    }
    else{
      my $ddg=$wssip*$ssipscores[$i]+$wevoef*$evoefscores[$i]+$offset;
      printf FILE "%-7.3f %-9.3f %-10.3f %s\n",$ddg,$ssipscores[$i],$evoefscores[$i],$mutants[$i];
    }
  }
  close FILE;
}
elsif($forcefield eq 'SSIP'){
  `$run_ialign $ialign_pdb $isscore structure_align.out`;
  `$run_seqalign $ialign_pdb structure_align.out sequence_align.out`;
  `$get_ssip_score $mutList structure_align.out sequence_align.out $isscore ssip_score.txt`;
  open FILE,"<$mutList";
  chomp(my @mutants=<FILE>);
  close FILE;
  open FILE,"<ssip_score.txt";
  chomp(my @ssipscores=<FILE>);
  close FILE;
  open FILE,">result.txt";
  printf FILE "DDG     SSIPscore mutations\n";
  for(my $i=0;$i<@mutants;$i++){
    printf FILE "%-7.3f %-9.3f %s\n",$ssipscores[$i],$ssipscores[$i],$mutants[$i];
  }
  close FILE;
}
else{
  `$run_evoef $pdb $mutList evoef_score.txt`;
  open FILE,"<$mutList";
  chomp(my @mutants=<FILE>);
  close FILE;
  open FILE,"<evoef_score.txt";
  chomp(my @evoefscores=<FILE>);
  close FILE;
  open FILE,">result.txt";
  printf FILE "DDG     EvoEFscore mutations\n";
  for(my $i=0;$i<@mutants;$i++){
    printf FILE "%-7.3f %-10.3f %s\n",$evoefscores[$i],$evoefscores[$i],$mutants[$i];
  }
  close FILE;
}

# Clean up split PDB
unlink $ialign_pdb if($split ne "" && -f $ialign_pdb);

my $finishtime = Benchmark->new;
my $timespent = timediff($finishtime,$starttime);
print "time elapsed for SSIPe prediction: ". timestr($timespent),"\n";
exit;
