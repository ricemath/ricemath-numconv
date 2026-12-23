package Math::RiceMath::Numconv::FFI;

use strict;
use warnings;

use Carp                           qw(croak);
use File::Spec                     ();
use FFI::Platypus 2.00             ();
use FFI::Platypus::Buffer          qw(scalar_to_buffer buffer_to_scalar);
use Math::RiceMath::Numconv::Error ();

our $VERSION = '0.0.0';

package Math::RiceMath::Numconv::FFI::I128;    ## no critic (Modules::ProhibitMultiplePackages) -- one file holds the C records
use FFI::Platypus::Record;
record_layout_1( sint64 => 'high', uint64 => 'low' );

package Math::RiceMath::Numconv::FFI::U128;    ## no critic (Modules::ProhibitMultiplePackages) -- one file holds the C records
use FFI::Platypus::Record;
record_layout_1( uint64 => 'high', uint64 => 'low' );

package Math::RiceMath::Numconv::FFI::Detail;    ## no critic (Modules::ProhibitMultiplePackages) -- one file holds the C records
use FFI::Platypus::Record;
record_layout_1(
    sint32 => 'kind',
    opaque => 'argument',
    size_t => 'argument_len',
    opaque => 'reason',
    size_t => 'reason_len',
    size_t => 'expected',
    size_t => 'found',
);

package Math::RiceMath::Numconv::FFI;            ## no critic (Modules::ProhibitMultiplePackages) -- one file holds the C records

my %ERROR_CLASS = (
    1 => 'Invalid',
    2 => 'Length',
    3 => 'Overflow',
    4 => 'Null',
    5 => 'Internal',
);

my $ffi;

sub library_path {
    my $env = $ENV{RICEMATH_NUMCONV_LIB};
    return $env if defined $env && length $env;
    my $suffix = $^O eq 'darwin' ? 'dylib' : 'so';
    my $file   = "libricemath_numconv_capi.$suffix";
    my $root
        = File::Spec->catdir( ( File::Spec->splitpath(__FILE__) )[1], ( File::Spec->updir() ) x 5 );
    return File::Spec->catfile( $root, 'target', 'release', $file );
}

sub _load {
    my $path = library_path();
    if ( !-f $path ) {
        Math::RiceMath::Numconv::Error::LibraryNotFound->throw(
            message => 'C library not found: set RICEMATH_NUMCONV_LIB to a path, or build '
                . "target/release/libricemath_numconv_capi.so (looked for $path)",
            reason => "missing $path",
        );
    }
    my $new = FFI::Platypus->new( api => 2, lib => $path );
    $new->type( 'record(Math::RiceMath::Numconv::FFI::I128)'   => 'i128' );
    $new->type( 'record(Math::RiceMath::Numconv::FFI::U128)'   => 'u128' );
    $new->type( 'record(Math::RiceMath::Numconv::FFI::Detail)' => 'detail' );
    return $new;
}

sub ffi {
    $ffi //= _load();
    return $ffi;
}

# Native type for each argument or result kind.
my %NATIVE = (
    i128 => 'i128',
    u128 => 'u128',
    u16  => 'uint16',
    u32  => 'uint32',
    text => 'opaque',
    buf  => 'opaque',
);

sub function {
    my ( $c_name, @types ) = @_;
    my @native = map { $NATIVE{$_} // $_ } @types;
    return ffi()->function( $c_name => [@native] => 'sint32' );
}

sub new_detail {
    return Math::RiceMath::Numconv::FFI::Detail->new;
}

sub _record_for {
    my ( $type, $value ) = @_;
    my $class = 'Math::RiceMath::Numconv::FFI::' . uc $type;
    croak 'value must be a hash ref with high and low' if ref $value ne 'HASH';
    return $class->new( high => $value->{high}, low => $value->{low} );
}

sub to_record {
    my ( $type, $value ) = @_;
    return _record_for( $type, $value );
}

sub new_record {
    my ($type) = @_;
    my $class = 'Math::RiceMath::Numconv::FFI::' . uc $type;
    return $class->new( high => 0, low => 0 );
}

sub text_pointer {
    my ($ref) = @_;
    my $copy = defined ${$ref} ? ${$ref} : q{};
    utf8::encode($copy);
    ${$ref} = $copy;
    my ( $ptr, $len ) = scalar_to_buffer( ${$ref} );
    return ( $ptr, $len );
}

sub throw_detail {
    my ( $status, $detail ) = @_;
    my $kind  = $detail->kind;
    my $class = 'Math::RiceMath::Numconv::Error::' . ( $ERROR_CLASS{$status} // 'Internal' );
    my $field
        = $detail->argument ? buffer_to_scalar( $detail->argument, $detail->argument_len ) : q{};
    my $why = $detail->reason ? buffer_to_scalar( $detail->reason, $detail->reason_len ) : q{};
    utf8::decode($field);
    utf8::decode($why);
    return $class->throw(
        status    => $status,
        kind      => $kind,
        kind_name => Math::RiceMath::Numconv::Error->kind_name_of($kind),
        field     => $field,
        reason    => $why,
        expected  => $detail->expected,
        found     => $detail->found,
    );
}

1;

__END__

=head1 NAME

Math::RiceMath::Numconv::FFI - internal FFI::Platypus plumbing

=head1 DESCRIPTION

Internal. Finds the C library, defines the records of the C header and
turns a non-zero status with its detail into an error object.
The library is the file in C<RICEMATH_NUMCONV_LIB>, or
C<target/release/libricemath_numconv_capi.so> (C<.dylib> on macOS)
under the repository root.
When neither exists, it dies with C<Math::RiceMath::Numconv::Error::LibraryNotFound>.

=head1 FUNCTIONS

=head2 library_path

Gives the path of the C library.

=head2 ffi

Gives the shared L<FFI::Platypus> object.

=head2 function

Gives a callable for a C function from its name and argument types.

=head2 new_detail

Makes an empty detail record.

=head2 to_record

Makes an integer record from a hash ref with C<high> and C<low>.

=head2 new_record

Makes an empty integer record.

=head2 text_pointer

Encodes a text and gives its pointer and length.

=head2 throw_detail

Dies with the error class of a status and its detail.

=head1 LICENSE

MIT OR Apache-2.0

=cut
