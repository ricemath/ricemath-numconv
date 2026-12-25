package main;

use strict;
use warnings;
use Carp qw(croak);
use Test2::V0;
use File::Spec ();
use FindBin    ();

my $perl_dir = File::Spec->catdir( $FindBin::Bin, File::Spec->updir() );
my $script   = File::Spec->catfile( $perl_dir, 'examples', 'example.pl' );
my $doc      = File::Spec->catfile( $perl_dir, File::Spec->updir(), 'docs', 'perl.md' );
my $marker   = '<!-- expected output of perl/examples/example.pl -->';

sub slurp {
    my ($path) = @_;
    open my $fh, '<', $path or croak "$path: $!";
    local $/ = undef;
    my $text = <$fh>;
    close $fh or croak "$path: $!";
    return $text;
}

my $md = slurp($doc);

# The block that follows the marker.
my ($expected) = $md =~ m{\Q$marker\E\s*\n```text\n(.*?)```}xms;
ok( defined $expected, 'the document has the marker and a text block' );

my $lib = File::Spec->catdir( $perl_dir, 'lib' );
open my $pipe, '-|', $^X, "-I$lib", $script or croak "run: $!";
my $run = do { local $/ = undef; <$pipe> };
close $pipe;
is( $? >> 8, 0, 'the example exits with 0' );

my @want = split /\n/xms, defined $expected ? $expected : q{};
my @got  = split /\n/xms, $run;
my $end  = @want > @got ? $#want : $#got;
my @bad  = grep { ( $want[$_] // '<none>' ) ne ( $got[$_] // '<none>' ) } 0 .. $end;
my $diff = join q{; }, map {
    sprintf 'line %d: doc "%s", run "%s"', $_ + 1, $want[$_] // '<none>', $got[$_] // '<none>'
} @bad;
is( $diff, q{}, 'the output of the example equals the text block of the document' );

# The perl block equals the script.
my ($code) = $md =~ m{example[.]pl`:\s*\n```perl\n(.*?)```}xms;
is( $code, slurp($script), 'the perl block of the document equals the script' );

# Every exported name is in the document.
require Math::RiceMath::Numconv;
require Math::RiceMath::Numconv::Fraction;
my @names = ( @Math::RiceMath::Numconv::EXPORT_OK, @Math::RiceMath::Numconv::Fraction::EXPORT_OK );
cmp_ok( scalar @names, '>', 0, 'the modules export names' );
for my $name (@names) {
    like( $md, qr{\b\Q$name\E\b}xms, "the document names $name" );
}

done_testing;

1;
