package main;

use strict;
use warnings;
use Test2::V0;
use FindBin ();
use lib "$FindBin::Bin/lib";
use Replay qw(read_results table run_line);

my $path = $ENV{RICEMATH_NUMCONV_RESULTS};
if ( !defined $path || $path eq q{} ) {
    fail('RICEMATH_NUMCONV_RESULTS is not set: run tools/gate.sh or set the variable');
    done_testing;
    exit 1;
}

my ( $rows, $end ) = read_results($path);
ok( defined $end, 'the results file has an END line' );
is( scalar @{$rows}, $end, 'the R count equals END' );
cmp_ok( scalar @{$rows}, '>', 0, 'the file has R lines (the producer ran)' );

my %seen;
my @diff;
my $count = 0;
for my $row ( @{$rows} ) {
    my ( undef, undef, undef, $name, undef, $want_result, $want_status, $want_detail ) = @{$row};
    my ($function) = split /:/xms, $name;
    $seen{$function}++;
    my ( $status, $result, $detail ) = run_line($row);
    $count++;
    next if $status == $want_status && $result eq $want_result && $detail eq $want_detail;
    push @diff, "$name: want $want_status $want_result $want_detail, got $status $result $detail";
}
my $first = $#diff < 9 ? $#diff : 9;
my $same  = is( scalar @diff, 0, 'every R line has the same status, result bits and detail field' );
if ( !$same ) {
    note $_ for @diff[ 0 .. $first ];
}
my $n_diff = scalar @diff;
note "replayed $count lines, $n_diff differences";

my %in_file = map { ( split /:/xms, $_->[3] )[0] => 1 } @{$rows};
for my $function ( sort keys %in_file ) {
    ok( exists table()->{$function}, "table has $function" );
}
my @expected = qw(roman cardinal ordinal ordinal_number balanced_ternary radix negative_radix
    parse_roman parse_cardinal);
for my $function (@expected) {
    ok( $seen{$function}, "function $function has a line" );
}

done_testing;

1;
