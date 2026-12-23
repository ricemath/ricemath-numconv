package main;

use strict;
use warnings;
use Carp qw(croak);
use Test2::V0;
use File::Find ();
use File::Spec ();
use FindBin    ();

my $perl_dir = File::Spec->catdir( $FindBin::Bin, File::Spec->updir() );
my $cargo    = File::Spec->catfile( $perl_dir, File::Spec->updir(), 'Cargo.toml' );

sub read_lines {
    my ($path) = @_;
    open my $fh, '<', $path or croak "$path: $!";
    my @lines = <$fh>;
    close $fh or croak "$path: $!";
    chomp @lines;
    return @lines;
}

my %on_disk;
File::Find::find(
    {   no_chdir => 1,
        wanted   => sub {
            return if -d $_;
            my $rel = File::Spec->abs2rel( $File::Find::name, $perl_dir );
            $rel =~ s{\\}{/}gxms;
            $on_disk{$rel} = 1;
        },
    },
    $perl_dir,
);

my %listed = map { ( $_ => 1 ) }
    grep {m{\S}xms} read_lines( File::Spec->catfile( $perl_dir, 'MANIFEST' ) );

is( [ grep { !$listed{$_} } sort keys %on_disk ], [], 'every file of perl/ is in MANIFEST' );
is( [ grep { !$on_disk{$_} } sort keys %listed ], [], 'every MANIFEST line exists' );

my ($cargo_line)    = grep {m{\A version \s* = \s* "}xms} read_lines($cargo);
my ($cargo_version) = $cargo_line =~ m{"([^"]+)"}xms;

ok( lives { require Math::RiceMath::Numconv }, 'the module loads' );
is( $Math::RiceMath::Numconv::VERSION, $cargo_version, '$VERSION equals Cargo.toml version' );

done_testing;

1;
