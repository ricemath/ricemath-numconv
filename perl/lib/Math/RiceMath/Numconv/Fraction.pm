package Math::RiceMath::Numconv::Fraction;

use strict;
use warnings;

use Exporter 'import';
use Math::BigInt                 ();
use Math::RiceMath::Numconv::FFI ();
use FFI::Platypus::Buffer        ();

our $VERSION = '0.1.0';

our @EXPORT_OK = qw(
    decimal_text_to_fraction float_to_fraction_exact best_fraction best_fraction_exact
    best_fraction_text nearest_fraction_of nearest_fraction_error write_mixed write_fraction
    parse_fraction is_terminating_decimal decimal_digits_needed fraction_to_decimal_text
    write_feet_inches
);

my $DEFAULT_SIZE = 1024;
my %ROUNDING     = ( 'half-even' => 0, 'half-up' => 1, 'toward-zero' => 2 );
my $TWO64        = Math::BigInt->new(2)->bpow(64);

# A whole number is a decimal string, a Perl integer or a Math::BigInt.
# The C record holds it as two 64-bit halves.
sub _record {
    my ( $type, $value ) = @_;
    my $big = Math::BigInt->new("$value");
    if ( $big->is_nan ) {
        Math::RiceMath::Numconv::Error::Invalid->throw(
            status    => 1,
            kind      => 0,
            kind_name => 'invalid',
            field     => 'number',
            reason    => 'not a whole number',
            expected  => 0,
            found     => 0,
        );
    }
    my $low  = $big->copy->bmod($TWO64);
    my $high = $big->copy->bsub($low)->bdiv($TWO64);
    $high = $high->bsub($TWO64)
        if $type eq 'i128' && $high->bcmp( Math::BigInt->new(2)->bpow(63) ) >= 0;
    return Math::RiceMath::Numconv::FFI::to_record( $type, { high => "$high", low => "$low" } );
}

sub _big {
    my ( $type, $rec ) = @_;
    my $high = Math::BigInt->new( $rec->high );
    return $high->bmul($TWO64)->badd( Math::BigInt->new( $rec->low ) );
}

# A fraction is a hash ref { num => '...', den => '...' } of decimal strings.
sub _fraction {
    my ( $num, $den ) = @_;
    return { num => _big( 'i128', $num )->bstr, den => _big( 'u128', $den )->bstr };
}

sub _text_args {
    my ($text) = @_;
    my $copy = defined $text ? "$text" : q{};
    utf8::encode($copy);
    my ( $ptr, $len ) = FFI::Platypus::Buffer::scalar_to_buffer($copy);
    return ( \$copy, $ptr, $len );
}

sub _run {
    my ( $name, $types, @args ) = @_;
    my $code
        = Math::RiceMath::Numconv::FFI::ffi()->function( "rm_numconv_$name" => $types => 'sint32' );
    my $detail = Math::RiceMath::Numconv::FFI::new_detail();
    my $status = $code->( @args, $detail );
    Math::RiceMath::Numconv::FFI::throw_detail( $status, $detail ) if $status != 0;
    return;
}

sub _fraction_out {
    my ( $name, $types, @args ) = @_;
    my $num = Math::RiceMath::Numconv::FFI::new_record('i128');
    my $den = Math::RiceMath::Numconv::FFI::new_record('u128');
    _run( $name, [ @{$types}, 'i128*', 'u128*', 'detail*' ], @args, $num, $den );
    return _fraction( $num, $den );
}

sub _text_out {
    my ( $name, $types, $size, @args ) = @_;
    my $buf    = "\0" x $size;
    my ($ptr)  = FFI::Platypus::Buffer::scalar_to_buffer($buf);
    my $needed = 0;
    _run( $name, [ @{$types}, 'opaque', 'size_t', 'size_t*', 'detail*' ],
        @args, $ptr, $size, \$needed );
    my $text = substr $buf, 0, $needed;
    utf8::decode($text);
    return $text;
}

sub decimal_text_to_fraction {
    my ($text) = @_;
    my ( $keep, $ptr, $len ) = _text_args($text);
    return _fraction_out( 'decimal_text_to_fraction', [ 'opaque', 'size_t' ], $ptr, $len );
}

sub float_to_fraction_exact {
    my ($x) = @_;
    return _fraction_out( 'float_to_fraction_exact', ['double'], $x );
}

sub best_fraction {
    my ( $x, $max ) = @_;
    return _fraction_out( 'best_fraction', [ 'double', 'uint64' ], $x, $max );
}

sub best_fraction_exact {
    my ( $num, $den, $max ) = @_;
    return _fraction_out(
        'best_fraction_exact',
        [ 'i128', 'u128', 'uint64' ],
        _record( 'i128', $num ),
        _record( 'u128', $den ), $max
    );
}

sub best_fraction_text {
    my ( $text, $max ) = @_;
    my ( $keep, $ptr, $len ) = _text_args($text);
    return _fraction_out( 'best_fraction_text', [ 'opaque', 'size_t', 'uint64' ], $ptr, $len,
        $max );
}

sub nearest_fraction_of {
    my ( $x, $den ) = @_;
    my $whole = Math::RiceMath::Numconv::FFI::new_record('i128');
    my $num   = Math::RiceMath::Numconv::FFI::new_record('i128');
    my $out   = Math::RiceMath::Numconv::FFI::new_record('u128');
    _run( 'nearest_fraction_of', [ 'double', 'uint64', 'i128*', 'i128*', 'u128*', 'detail*' ],
        $x, $den, $whole, $num, $out );
    return {
        whole => _big( 'i128', $whole )->bstr,
        num   => _big( 'i128', $num )->bstr,
        den   => _big( 'u128', $out )->bstr
    };
}

sub nearest_fraction_error {
    my ( $x, $den ) = @_;
    my $out = 0.0;
    _run( 'nearest_fraction_error', [ 'double', 'uint64', 'double*', 'detail*' ], $x, $den, \$out );
    return $out;
}

sub write_mixed {
    my ( $num, $den, $size ) = @_;
    return _text_out(
        'write_mixed',
        [ 'i128', 'u128' ],
        $size // $DEFAULT_SIZE,
        _record( 'i128', $num ),
        _record( 'u128', $den )
    );
}

sub write_fraction {
    my ( $num, $den, $size ) = @_;
    return _text_out(
        'write_fraction',
        [ 'i128', 'u128' ],
        $size // $DEFAULT_SIZE,
        _record( 'i128', $num ),
        _record( 'u128', $den )
    );
}

sub parse_fraction {
    my ($text) = @_;
    my ( $keep, $ptr, $len ) = _text_args($text);
    return _fraction_out( 'parse_fraction', [ 'opaque', 'size_t' ], $ptr, $len );
}

sub is_terminating_decimal {
    my ($den) = @_;
    my $out = 0;
    _run(
        'is_terminating_decimal',
        [ 'u128', 'uint8*', 'detail*' ],
        _record( 'u128', $den ), \$out
    );
    return $out ? 1 : 0;
}

sub decimal_digits_needed {
    my ($den) = @_;
    my $out = 0;
    _run(
        'decimal_digits_needed',
        [ 'u128', 'uint32*', 'detail*' ],
        _record( 'u128', $den ), \$out
    );
    return $out;
}

sub fraction_to_decimal_text {
    my ( $num, $den, $digits, $rounding, $size ) = @_;
    $rounding //= 'half-even';
    my $code = $ROUNDING{$rounding};
    if ( !defined $code ) {
        Math::RiceMath::Numconv::Error::Invalid->throw(
            status    => 1,
            kind      => 0,
            kind_name => 'invalid',
            field     => 'rounding',
            reason    => 'use half-even, half-up or toward-zero',
            expected  => 0,
            found     => 0,
        );
    }
    $size //= $DEFAULT_SIZE;
    my $buf    = "\0" x $size;
    my ($ptr)  = FFI::Platypus::Buffer::scalar_to_buffer($buf);
    my $needed = 0;
    my $exact  = 0;
    _run(
        'fraction_to_decimal_text',
        [ 'i128', 'u128', 'uint32', 'uint32', 'opaque', 'size_t', 'size_t*', 'uint8*', 'detail*' ],
        _record( 'i128', $num ),
        _record( 'u128', $den ),
        $digits,
        $code,
        $ptr,
        $size,
        \$needed,
        \$exact
    );
    return ( substr( $buf, 0, $needed ), $exact ? 1 : 0 );
}

sub write_feet_inches {
    my ( $inches, $den, $size ) = @_;
    return _text_out(
        'write_feet_inches',
        [ 'double', 'uint64' ],
        $size // $DEFAULT_SIZE,
        $inches, $den
    );
}

1;

__END__

=head1 NAME

Math::RiceMath::Numconv::Fraction - exact fractions, best fractions and mixed numbers

=head1 SYNOPSIS

    use Math::RiceMath::Numconv::Fraction qw(best_fraction write_mixed);
    my $f = best_fraction( 3.141592653589793, 10 );    # { num => '22', den => '7' }
    print write_mixed( 133, 26 ), "\n";                # 5 3/26

=head1 DESCRIPTION

Binds the fraction functions of the C library. A fraction is a hash ref
C<< { num => '...', den => '...' } >> of decimal strings (the numerator is signed up to
2**127 - 1, the denominator is up to 2**128 - 1; a larger value dies with an
C<Overflow> error). A whole number argument is a Perl integer, a decimal string
or a L<Math::BigInt>. Text is UTF-8. A writer takes an optional last argument, the
buffer size in bytes (default 1024). The functions use C<double> only.

=head1 FUNCTIONS

=head2 decimal_text_to_fraction

Gives the exact fraction of decimal text such as C<0.125>.

=head2 float_to_fraction_exact

Gives the exact fraction of a double.

=head2 best_fraction

Gives the nearest fraction of a double with a denominator up to a limit.

=head2 best_fraction_exact

Gives the nearest fraction of a fraction with a denominator up to a limit.

=head2 best_fraction_text

Gives the nearest fraction of decimal text with a denominator up to a limit.

=head2 nearest_fraction_of

Gives C<< { whole, num, den } >> of the nearest fraction with a given denominator.

=head2 nearest_fraction_error

Gives the distance of a double to that nearest fraction.

=head2 write_mixed

Writes a fraction as a mixed number such as C<133 15/26>.

=head2 write_fraction

Writes a fraction such as C<37/16>.

=head2 parse_fraction

Reads C<3/4>, C<1 1/2> or a vulgar fraction character such as C<U+00BD>.

=head2 is_terminating_decimal

Tells if a denominator gives a finite decimal.

=head2 decimal_digits_needed

Gives the digits after the point that a terminating denominator needs.

=head2 fraction_to_decimal_text

Gives C<( $text, $exact )>. C<$rounding> is C<half-even>, C<half-up> or C<toward-zero>.

=head2 write_feet_inches

Writes inches as feet, inches and a fraction, such as C<1' 2 3/8">.

=head1 ERRORS

A C status dies with an object of a subclass of L<Math::RiceMath::Numconv::Error>.

=head1 LICENSE

MIT OR Apache-2.0

=cut
