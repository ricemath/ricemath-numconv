package main;

use strict;
use warnings;
use Math::RiceMath::Numconv qw(
    write_roman parse_roman write_cardinal write_ordinal_number
    write_radix parse_cardinal
);

sub num { my ($low) = @_; return { high => 0, low => $low }; }

print 'roman: ', write_roman(1994),               "\n";
print 'year: ',  parse_roman('MCMXCIV'),          "\n";
print 'words: ', write_cardinal( num(21) ),       "\n";
print 'place: ', write_ordinal_number( num(22) ), "\n";
print 'hex: ',   write_radix( num(255), 16 ),     "\n";

my $value = eval { parse_cardinal('banana') };
my $err   = $@;
if ( !defined $value && ref $err && $err->isa('Math::RiceMath::Numconv::Error::Invalid') ) {
    print 'error: ', $err->kind_name, ' status ', $err->status, "\n";
}

1;
