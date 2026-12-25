package main;

use strict;
use warnings;
use Test2::V0;
use Carp                              qw(croak);
use File::Spec                        ();
use FindBin                           ();
use Math::RiceMath::Numconv::Fraction qw(
    decimal_text_to_fraction best_fraction_text parse_fraction write_mixed nearest_fraction_of
    best_fraction write_fraction
);

# Replay of tests/fixtures/fraction.tsv, read in place (columns: function, args, error, value).
my $path = File::Spec->catfile( $FindBin::Bin, ( File::Spec->updir() ) x 2,
    'tests', 'fixtures', 'fraction.tsv' );
open my $fh, '<:encoding(UTF-8)', $path or croak "$path: $!";
my %rows;
while ( my $line = <$fh> ) {
    chomp $line;
    next if $line =~ m{\A\#}xms || $line =~ m{\Afunction\t}xms;
    my @col = split /\t/xms, $line, -1;
    push @{ $rows{ $col[0] } }, \@col;
}
close $fh or croak "$path: $!";

sub text { my ($f) = @_; return "$f->{num}/$f->{den}"; }

for my $r ( @{ $rows{decimal_text_to_fraction} } ) {
    is( text( decimal_text_to_fraction( $r->[1] ) ), $r->[3], "decimal_text_to_fraction $r->[1]" );
}
for my $r ( @{ $rows{best_fraction_text} } ) {
    my ( $t, $m ) = split /;/xms, $r->[1];
    is( text( best_fraction_text( $t, $m ) ), $r->[3], "best_fraction_text $r->[1]" );
}
for my $r ( @{ $rows{write_mixed} } ) {
    my ( $n, $d ) = split /;/xms, $r->[1];
    is( write_mixed( $n, $d ), $r->[3], "write_mixed $r->[1]" );
}
for my $r ( @{ $rows{nearest_fraction_of} } ) {
    my ( $x, $d ) = split /;/xms, $r->[1];
    my $g = nearest_fraction_of( $x, $d );
    is( "$g->{whole},$g->{num},$g->{den}", $r->[3], "nearest_fraction_of $r->[1]" );
}
for my $r ( @{ $rows{parse_fraction} } ) {
    if ( $r->[2] ne q{} ) {
        ok( dies { parse_fraction( $r->[1] ) }, "parse_fraction rejects $r->[1]" );
    }
    else {
        is( text( parse_fraction( $r->[1] ) ), $r->[3], "parse_fraction $r->[1]" );
    }
}
is( text( best_fraction( 3.141592653589793, 10 ) ), '22/7',  'best_fraction pi' );
is( write_fraction( 37, 16 ),                       '37/16', 'write_fraction' );

# One invalid input: a zero denominator.
my $err = dies { write_mixed( 1, 0 ) };
isa_ok( $err, ['Math::RiceMath::Numconv::Error'], 'zero denominator is a structured error' );

done_testing;

1;
