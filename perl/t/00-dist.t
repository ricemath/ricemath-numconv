use strict;
use warnings;
use Test2::V0;
use File::Find ();
use File::Spec ();
use FindBin ();

my $perl_dir = File::Spec->catdir( $FindBin::Bin, File::Spec->updir() );
my $cargo    = File::Spec->catfile( $perl_dir, File::Spec->updir(), 'Cargo.toml' );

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

open my $mh, '<', File::Spec->catfile( $perl_dir, 'MANIFEST' ) or die "MANIFEST: $!";
my %listed = map { chomp; ( $_ => 1 ) } grep { m{\S}xms } <$mh>;
close $mh or die "MANIFEST: $!";

is( [ grep { !$listed{$_} } sort keys %on_disk ], [], 'every file of perl/ is in MANIFEST' );
is( [ grep { !$on_disk{$_} } sort keys %listed ],  [], 'every MANIFEST line exists' );

open my $ch, '<', $cargo or die "Cargo.toml: $!";
my $cargo_version;
while ( my $line = <$ch> ) {
    if ( $line =~ m{\A version \s* = \s* "([^"]+)"}xms ) {
        $cargo_version = $1;
        last;
    }
}
close $ch or die "Cargo.toml: $!";

require_ok('Math::RiceMath::Numconv');
is( $Math::RiceMath::Numconv::VERSION, $cargo_version, '$VERSION equals Cargo.toml version' );

done_testing;
