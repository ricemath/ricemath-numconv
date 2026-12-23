package main;

use strict;
use warnings;
use Carp qw(croak);
use Test2::V0;
use Cwd        ();
use File::Copy ();
use File::Find ();
use File::Path qw(make_path);
use File::Spec ();
use File::Temp qw(tempdir);
use FindBin ();

my $make = $ENV{MAKE} // 'make';
if ( system("$make -v >/dev/null 2>&1") != 0 ) {
    skip_all("$make is not installed on this host");
}

my $perl_dir = Cwd::abs_path( File::Spec->catdir( $FindBin::Bin, File::Spec->updir() ) );
my $tmp      = tempdir( CLEANUP => 1, TMPDIR => 1 );
my $copy     = File::Spec->catdir( $tmp, 'perl' );

# Copies perl/ to a place outside the tree.
File::Find::find(
    {   no_chdir => 1,
        wanted   => sub {
            my $rel = File::Spec->abs2rel( $File::Find::name, $perl_dir );
            my $to  = File::Spec->catfile( $copy, $rel );
            if   ( -d $File::Find::name ) { make_path($to); }
            else                          { File::Copy::copy( $File::Find::name, $to ) or croak "$rel: $!"; }
        },
    },
    $perl_dir,
);

my $here = Cwd::getcwd();
chdir $copy or croak "$copy: $!";

sub run_cmd {
    my @cmd = @_;
    open my $pipe, '-|', @cmd or croak "run: $!";
    my $text = do { local $/ = undef; <$pipe> };
    close $pipe;
    return $text;
}

my $out = run_cmd( $^X, 'Makefile.PL' );
is( $? >> 8, 0, 'perl Makefile.PL works' ) or note $out;

$out = run_cmd( $make, 'distcheck' );
is( $? >> 8, 0, 'make distcheck works' ) or note $out;
unlike( $out, qr{Not\ in\ MANIFEST|No\ such\ file}xms, 'distcheck finds no missing or extra file' );

$out = run_cmd( $make, 'dist' );
is( $? >> 8, 0, 'make dist works' ) or note $out;
my @tarball = glob 'Math-RiceMath-Numconv-*.tar.gz';
is( scalar @tarball, 1, 'make dist makes one tarball' );

chdir $here or croak "$here: $!";

done_testing;

1;
