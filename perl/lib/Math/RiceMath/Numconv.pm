package Math::RiceMath::Numconv;

use strict;
use warnings;

use Exporter 'import';
use Math::RiceMath::Numconv::Error ();
use Math::RiceMath::Numconv::FFI   ();

our $VERSION = '0.1.0';

# One line per public function: name, argument names with types, result kind.
# A writer result is 'text' (the out argument is a buffer size, default 1024).
# A parser result is a record type, or 'u16' for the Roman parser.
my @TABLE = (
    [ 'parse_cardinal',         ['text:text'],                           'i128' ],
    [ 'write_radix',            [ 'value:i128', 'base:u32', 'out:buf' ], 'text' ],
    [ 'parse_radix',            [ 'text:text', 'base:u32' ],             'i128' ],
    [ 'write_negative_radix',   [ 'value:i128', 'base:u32', 'out:buf' ], 'text' ],
    [ 'parse_negative_radix',   [ 'text:text', 'base:u32' ],             'i128' ],
    [ 'write_balanced_ternary', [ 'value:i128', 'out:buf' ],             'text' ],
    [ 'parse_balanced_ternary', ['text:text'],                           'i128' ],
    [ 'write_roman',            [ 'value:u16', 'out:buf' ],              'text' ],
    [ 'parse_roman',            ['text:text'],                           'u16' ],
    [ 'write_cardinal',         [ 'value:i128', 'out:buf' ],             'text' ],
    [ 'write_ordinal',          [ 'value:u128', 'out:buf' ],             'text' ],
    [ 'write_ordinal_number',   [ 'value:u128', 'out:buf' ],             'text' ],
);

our @EXPORT_OK = map { $_->[0] } @TABLE;

my $DEFAULT_SIZE = 1024;

# Gives the C argument list of one Perl argument; $keep holds buffers alive.
sub _c_args {
    my ( $spec, $arg, $keep ) = @_;
    my ( $name, $type ) = split /:/xms, $spec;
    if ( $type eq 'text' ) {
        my $copy = $arg;
        push @{$keep}, \$copy;
        my ( $ptr, $len ) = Math::RiceMath::Numconv::FFI::text_pointer( \$copy );
        return ( $ptr, $len );
    }
    if ( $type eq 'i128' || $type eq 'u128' ) {
        my $rec = Math::RiceMath::Numconv::FFI::to_record( $type, $arg );
        push @{$keep}, $rec;
        return ($rec);
    }
    return ($arg);
}

sub _native {
    my ($type) = @_;
    my %map = ( text => [ 'opaque', 'size_t' ], u32 => ['uint32'], u16 => ['uint16'] );
    return @{ $map{$type} // [$type] };
}

sub _make_function {
    my ( $name, $specs, $result ) = @_;
    my @in      = grep { $_ !~ m{\Aout:}xms } @{$specs};
    my @types   = map  { ( split /:/xms )[1] } @in;
    my $is_text = $result eq 'text';
    my $c_types = [ map { _native($_) } @types ];
    my @tail
        = $is_text
        ? ( 'opaque', 'size_t', 'size_t*' )
        : ( $result eq 'u16' ? 'uint16*' : "$result*" );
    $c_types = [ @{$c_types}, @tail, 'detail*' ];
    my $code;
    return sub {
        my @arg = @_;
        $code //= Math::RiceMath::Numconv::FFI::ffi()
            ->function( "rm_numconv_$name" => $c_types => 'sint32' );
        my $size = $is_text ? ( @arg > @in ? pop @arg : $DEFAULT_SIZE ) : 0;
        my @keep;
        my @c      = map { _c_args( $in[$_], $arg[$_], \@keep ) } 0 .. $#in;
        my $detail = Math::RiceMath::Numconv::FFI::new_detail();
        return $is_text
            ? _call_writer( $code, \@c, $size, $detail )
            : _call_parser( $code, \@c, $result, $detail );
    };
}

sub _call_writer {
    my ( $code, $c, $size, $detail ) = @_;
    my $buf    = "\0" x $size;
    my ($ptr)  = FFI::Platypus::Buffer::scalar_to_buffer($buf);
    my $needed = 0;
    my $status = $code->( @{$c}, $ptr, $size, \$needed, $detail );
    Math::RiceMath::Numconv::FFI::throw_detail( $status, $detail ) if $status != 0;
    return substr $buf, 0, $needed;
}

sub _call_parser {
    my ( $code, $c, $result, $detail ) = @_;
    my $out    = $result eq 'u16' ? 0 : Math::RiceMath::Numconv::FFI::new_record($result);
    my $status = $code->( @{$c}, ( $result eq 'u16' ? \$out : $out ), $detail );
    Math::RiceMath::Numconv::FFI::throw_detail( $status, $detail ) if $status != 0;
    return $result eq 'u16' ? $out : { high => $out->high, low => $out->low };
}

for my $row (@TABLE) {
    my ( $name, $specs, $result ) = @{$row};
    my $sub = _make_function( $name, $specs, $result );
    no strict 'refs';    ## no critic (TestingAndDebugging::ProhibitNoStrict) -- subs are made from one table
    *{$name} = $sub;
}

1;

__END__

=head1 NAME

Math::RiceMath::Numconv - number conversion through the ricemath-numconv C library

=head1 SYNOPSIS

    use Math::RiceMath::Numconv ();
    print "$Math::RiceMath::Numconv::VERSION\n";

=head1 DESCRIPTION

This module binds the C library of ricemath-numconv with L<FFI::Platypus>.
It has no XS code. This first part only makes the dist. Later parts add the functions.


=head1 FUNCTIONS

An integer of 128 bits is a hash ref C<< { high => ..., low => ... } >>
as in the C header. A writer takes an optional last argument, the buffer
size in bytes (default 1024), and returns the text. A parser returns the
integer as a hash ref, or a number for C<parse_roman>.

=head2 parse_cardinal

Calls C<rm_numconv_parse_cardinal> of the C library.

=head2 write_radix

Calls C<rm_numconv_write_radix> of the C library.

=head2 parse_radix

Calls C<rm_numconv_parse_radix> of the C library.

=head2 write_negative_radix

Calls C<rm_numconv_write_negative_radix> of the C library.

=head2 parse_negative_radix

Calls C<rm_numconv_parse_negative_radix> of the C library.

=head2 write_balanced_ternary

Calls C<rm_numconv_write_balanced_ternary> of the C library.

=head2 parse_balanced_ternary

Calls C<rm_numconv_parse_balanced_ternary> of the C library.

=head2 write_roman

Calls C<rm_numconv_write_roman> of the C library.

=head2 parse_roman

Calls C<rm_numconv_parse_roman> of the C library.

=head2 write_cardinal

Calls C<rm_numconv_write_cardinal> of the C library.

=head2 write_ordinal

Calls C<rm_numconv_write_ordinal> of the C library.

=head2 write_ordinal_number

Calls C<rm_numconv_write_ordinal_number> of the C library.

=head1 ERRORS

A non-zero status of the C library dies with an object of a subclass of
L<Math::RiceMath::Numconv::Error>: C<Invalid>, C<Length>, C<Overflow>,
C<Null> or C<Internal>. The object has the fields of the C detail.
A missing C library dies with C<LibraryNotFound>.

=head1 LICENSE

MIT OR Apache-2.0

=cut

