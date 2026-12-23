package main;

use strict;
use warnings;
use Test2::V0;
use Math::RiceMath::Numconv qw(
    parse_cardinal write_radix parse_radix write_negative_radix parse_negative_radix
    write_balanced_ternary parse_balanced_ternary write_roman parse_roman
    write_cardinal write_ordinal write_ordinal_number
);
use Carp       qw(croak);
use File::Spec ();
use FindBin    ();

# Expected bits come from one run of the Rust functions of the core (the
# integration tests of tests/radix.rs, roman.rs, words.rs and parse.rs).
sub num { my ($low) = @_; return { high => 0, low => $low }; }
my $minus_one = { high => -1, low => 18_446_744_073_709_551_615 };

is( write_radix( num(255), 16 ),        'ff',           'write_radix 255 base 16' );
is( write_radix( $minus_one, 2 ),       '-1',           'write_radix -1 base 2' );
is( parse_radix( 'ff', 16 ),            num(255),       'parse_radix ff' );
is( parse_radix( '-1', 10 ),            $minus_one,     'parse_radix -1' );
is( write_negative_radix( num(6), 2 ),  '11010',        'write_negative_radix 6 base -2' );
is( write_negative_radix( num(0), 10 ), '0',            'write_negative_radix 0' );
is( parse_negative_radix( '11010', 2 ), num(6),         'parse_negative_radix 11010' );
is( parse_negative_radix( '0', 10 ),    num(0),         'parse_negative_radix 0' );
is( write_balanced_ternary( num(5) ),   '+--',          'write_balanced_ternary 5' );
is( write_balanced_ternary($minus_one), '-',            'write_balanced_ternary -1' );
is( parse_balanced_ternary('+--'),      num(5),         'parse_balanced_ternary +--' );
is( parse_balanced_ternary('-'),        $minus_one,     'parse_balanced_ternary -' );
is( write_roman(1994),                  'MCMXCIV',      'write_roman 1994' );
is( write_roman(4),                     'IV',           'write_roman 4' );
is( parse_roman('MCMXCIV'),             1994,           'parse_roman MCMXCIV' );
is( parse_roman('IX'),                  9,              'parse_roman IX' );
is( write_cardinal( num(21) ),          'twenty-one',   'write_cardinal 21' );
is( write_cardinal($minus_one),         'minus one',    'write_cardinal -1' );
is( write_ordinal( num(21) ),           'twenty-first', 'write_ordinal 21' );
is( write_ordinal( num(3) ),            'third',        'write_ordinal 3' );
is( write_ordinal_number( num(22) ),    '22nd',         'write_ordinal_number 22' );
is( write_ordinal_number( num(11) ),    '11th',         'write_ordinal_number 11' );
is( parse_cardinal('twenty-one'),       num(21),        'parse_cardinal twenty-one' );
is( parse_cardinal('minus one'),        $minus_one,     'parse_cardinal minus one' );

# One error case per module: the class and the fields of the C detail.
my $err = dies { parse_cardinal('banana') };
isa_ok( $err, ['Math::RiceMath::Numconv::Error::Invalid'], 'parse: invalid class' );
is( $err->status,    1,         'parse: status' );
is( $err->kind_name, 'invalid', 'parse: kind name' );
like( $err->field, qr{\S}xms,      'parse: field' );
like( "$err",      qr{invalid}xms, 'parse: stringifies' );

$err = dies { parse_radix( 'zz', 10 ) };
isa_ok( $err, ['Math::RiceMath::Numconv::Error::Invalid'], 'radix: invalid class' );
is( $err->kind, 1, 'radix: kind' );

$err = dies { parse_radix( '1' x 200, 10 ) };
isa_ok( $err, ['Math::RiceMath::Numconv::Error::Overflow'], 'radix: overflow class' );
is( $err->status, 3, 'radix: overflow status' );

$err = dies { write_roman(0) };
isa_ok( $err, ['Math::RiceMath::Numconv::Error::Invalid'], 'roman: invalid class' );

$err = dies { write_cardinal( num(21), 3 ) };
isa_ok( $err, ['Math::RiceMath::Numconv::Error::Length'], 'words: length class' );
is( $err->status,   2,                   'words: status' );
is( $err->expected, length 'twenty-one', 'words: expected size' );
is( $err->found,    3,                   'words: found size' );

# Every exported name has POD.
my $pm = File::Spec->catfile( $FindBin::Bin, File::Spec->updir(), 'lib', 'Math', 'RiceMath',
    'Numconv.pm' );
open my $fh, '<', $pm or croak "$pm: $!";
my $text = do { local $/ = undef; <$fh> };
close $fh or croak "$pm: $!";
for my $name (@Math::RiceMath::Numconv::EXPORT_OK) {
    like( $text, qr{^=head2 \s+ \Q$name\E $}xms, "POD for $name" );
}
is( scalar @Math::RiceMath::Numconv::EXPORT_OK, 12, 'twelve functions' );

done_testing;

1;
